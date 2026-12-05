import { randomInt, randomUUID } from 'node:crypto';
import type { LeagueLimits, LeagueRecord, LeagueTotal } from '../db/leagueStore.js';
import type { Store } from '../db/store.js';
import { isLocalDate } from '../plays/playService.js';
import { dayNumber } from '../plays/streaks.js';

/** No 0/O or 1/I/L, so a code read aloud or retyped survives. */
const CODE_ALPHABET = '23456789ABCDEFGHJKMNPQRSTUVWXYZ';
export const CODE_LENGTH = 6;
export const MAX_LEAGUES_PER_PLAYER = 10;
export const MAX_MEMBERS = 50;
export const MAX_LEAGUE_NAME = 32;
export const MAX_DISPLAY_NAME = 20;
const limits: LeagueLimits = {
  leaguesPerPlayer: MAX_LEAGUES_PER_PLAYER,
  membersPerLeague: MAX_MEMBERS,
};
const tooManyLeagues = `You can be in at most ${MAX_LEAGUES_PER_PLAYER} leagues`;

export const periods = ['day', 'week', 'all'] as const;
export type Period = (typeof periods)[number];

export class LeagueError extends Error {
  constructor(
    readonly status: 400 | 404 | 409,
    message: string,
  ) {
    super(message);
  }
}

/** A league as an invitee or member sees it. Never carries player ids. */
export interface LeagueView {
  code: string;
  name: string;
  members: number;
}

export interface MyLeague extends LeagueView {
  /** The name the player goes by in this league. */
  you: string;
}

export interface BoardRow {
  /** 1 for the top; tied members share a rank. */
  rank: number;
  name: string;
  score: number;
  played: number;
  solved: number;
  you: boolean;
}

export interface Board {
  league: LeagueView;
  period: Period;
  /** First date counted, or null for all time. */
  from: string | null;
  to: string;
  rows: BoardRow[];
}

export interface LeagueServiceOptions {
  now?: () => Date;
  /** Tests pin the invite codes. */
  newCode?: () => string;
}

/**
 * Private leagues: a player starts one, shares its invite link, and members
 * compare daily, weekly and all-time scores. Guests can do all of it; their
 * name in a league is whatever they typed when they joined.
 */
export class LeagueService {
  private readonly now: () => Date;
  private readonly newCode: () => string;

  constructor(
    private readonly store: Store,
    options: LeagueServiceOptions = {},
  ) {
    this.now = options.now ?? (() => new Date());
    this.newCode = options.newCode ?? randomCode;
  }

  async create(playerId: string, name: string, displayName: string): Promise<MyLeague> {
    const leagueName = cleanName(name, MAX_LEAGUE_NAME, 'League name');
    const you = cleanName(displayName, MAX_DISPLAY_NAME, 'Your name');
    // A clash in 31^6 codes is rare; a few tries makes it vanishingly so.
    for (let attempt = 0; attempt < 5; attempt += 1) {
      const result = await this.store.createLeague(
        { id: randomUUID(), code: this.newCode(), name: leagueName, ownerId: playerId },
        you,
        limits,
      );
      if (result.outcome === 'tooManyLeagues') throw new LeagueError(409, tooManyLeagues);
      if (result.outcome === 'created') {
        return { code: result.league.code, name: result.league.name, members: 1, you };
      }
    }
    throw new Error('Could not find a free league code');
  }

  /** What an invite link shows before joining. */
  async preview(code: string): Promise<LeagueView> {
    const league = await this.find(code);
    return this.view(league);
  }

  /** Joins by invite code, or renames the player if already in. */
  async join(playerId: string, code: string, displayName: string): Promise<MyLeague> {
    const you = cleanName(displayName, MAX_DISPLAY_NAME, 'Your name');
    const league = await this.find(code);
    switch (await this.store.joinLeague(league.id, playerId, you, limits)) {
      case 'gone':
        throw new LeagueError(404, 'No league with that invite code');
      case 'full':
        throw new LeagueError(409, 'This league is full');
      case 'tooManyLeagues':
        throw new LeagueError(409, tooManyLeagues);
      case 'joined':
      case 'renamed':
        return { ...(await this.view(league)), you };
    }
  }

  async leave(playerId: string, code: string): Promise<void> {
    const league = await this.memberLeague(playerId, code);
    await this.store.leaveLeague(league.id, playerId);
  }

  async mine(playerId: string | undefined): Promise<MyLeague[]> {
    if (!playerId) return [];
    const leagues = await this.store.playerLeagues(playerId);
    return leagues.map((league) => ({
      code: league.code,
      name: league.name,
      members: league.members,
      you: league.displayName,
    }));
  }

  /**
   * The league's standings for the day, the ISO week (Monday on) or all time
   * up to [date], the player's local date. Only members see it.
   */
  async board(
    playerId: string | undefined,
    code: string,
    period: Period,
    date: string,
  ): Promise<Board> {
    if (!isLocalDate(date, this.now().toISOString().slice(0, 10))) {
      throw new LeagueError(400, 'date must be your local date');
    }
    const league = await this.memberLeague(playerId, code);
    const from = periodStart(period, date);
    const totals = await this.store.leagueTotals(league.id, from, date);
    return {
      league: { code: league.code, name: league.name, members: totals.length },
      period,
      from,
      to: date,
      rows: rank(totals, playerId),
    };
  }

  private async find(code: string): Promise<LeagueRecord> {
    const normal = normalizeCode(code);
    const league = normal ? await this.store.findLeague(normal) : undefined;
    if (!league) throw new LeagueError(404, 'No league with that invite code');
    return league;
  }

  /** The league, if the player is in it. Otherwise it looks missing. */
  private async memberLeague(playerId: string | undefined, code: string): Promise<LeagueRecord> {
    const league = await this.find(code);
    if (!playerId || !(await this.store.isMember(league.id, playerId))) {
      throw new LeagueError(404, 'You are not in this league');
    }
    return league;
  }

  private async view(league: LeagueRecord): Promise<LeagueView> {
    return {
      code: league.code,
      name: league.name,
      members: await this.store.memberCount(league.id),
    };
  }
}

export function randomCode(): string {
  let code = '';
  for (let i = 0; i < CODE_LENGTH; i += 1) {
    code += CODE_ALPHABET.charAt(randomInt(CODE_ALPHABET.length));
  }
  return code;
}

/** Upper case, without spaces or dashes; undefined if it cannot be a code. */
export function normalizeCode(code: string): string | undefined {
  const normal = code.replace(/[\s-]/g, '').toUpperCase();
  return new RegExp(`^[${CODE_ALPHABET}]{${CODE_LENGTH}}$`).test(normal) ? normal : undefined;
}

/** Trims, folds runs of whitespace and drops control characters. */
export function cleanName(raw: string, max: number, what: string): string {
  // Keeps U+200D, the joiner inside emoji like 👩‍⚕️.
  const name = raw.replace(
    // eslint-disable-next-line no-control-regex
    /[\u0000-\u001f\u007f-\u009f\u200b\u200c\u200e\u200f\u2028-\u202e]/g,
    '',
  );
  const folded = name.replace(/\s+/g, ' ').trim();
  if (folded.length === 0) throw new LeagueError(400, `${what} is empty`);
  if (Array.from(new Intl.Segmenter().segment(folded)).length > max) {
    throw new LeagueError(400, `${what} is longer than ${max} characters`);
  }
  return folded;
}

/** The first date a period counts, or null for all time. */
export function periodStart(period: Period, date: string): string | null {
  if (period === 'day') return date;
  if (period === 'all') return null;
  const day = dayNumber(date);
  const weekday = (new Date(day * 86_400_000).getUTCDay() + 6) % 7; // Monday = 0
  return new Date((day - weekday) * 86_400_000).toISOString().slice(0, 10);
}

/**
 * Highest score first, then more solved, then fewer played (the same score
 * in fewer cases is sharper). Members level on all three share a rank.
 */
export function rank(totals: readonly LeagueTotal[], playerId: string | undefined): BoardRow[] {
  const sorted = [...totals].sort(
    (a, b) => b.score - a.score || b.solved - a.solved || a.played - b.played,
  );
  const rows: BoardRow[] = [];
  sorted.forEach((total, index) => {
    const previous = sorted[index - 1];
    const tied =
      previous !== undefined &&
      previous.score === total.score &&
      previous.solved === total.solved &&
      previous.played === total.played;
    rows.push({
      rank: tied ? (rows[index - 1]?.rank ?? index + 1) : index + 1,
      name: total.displayName,
      score: total.score,
      played: total.played,
      solved: total.solved,
      you: total.playerId === playerId,
    });
  });
  return rows;
}
