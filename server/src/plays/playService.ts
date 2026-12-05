import { randomUUID } from 'node:crypto';
import type { Case, CardType } from '../cases/caseSchema.js';
import type { CaseStore } from '../cases/caseStore.js';
import {
  MAX_WRONG_CALLS,
  judgeAnswer,
  resultLabel,
  score,
  type Verdict,
} from '../cases/scoring.js';
import type { PlayRecord, Store } from '../db/store.js';
import { diagnoses } from '../diagnoses/diagnosisList.js';
import { computeStreaks, dayNumber, type Streaks } from './streaks.js';

export interface Debrief {
  diagnosis: string;
  pearl: string;
  author: string;
  score: number;
  label: string;
}

export interface CallOutcome {
  verdict: Verdict;
  /** Present once the case is over. */
  debrief?: Debrief;
}

/** Where the player is in today's case, so a reload resumes instead of restarting. */
export interface Progress {
  wrong: number;
  nearMisses: number;
  finished: boolean;
  /** Present once the case is over. */
  debrief?: Debrief;
}

export interface PlayerStats {
  played: number;
  solved: number;
  /** Whole percent of played cases solved, 0 when nothing is played. */
  solveRate: number;
  averageScore: number;
  /** Finished cases by result label ("Sharp call", "Transferred", ...). */
  labels: Record<string, number>;
  streak: Streaks;
  lastPlayed: string | null;
}

export class PlayError extends Error {
  constructor(
    readonly status: 400 | 404 | 409,
    message: string,
  ) {
    super(message);
  }
}

export interface PlayServiceOptions {
  /** The server clock; tests pin it. */
  now?: () => Date;
}

/**
 * Plays and stats for players. The server is the only judge: a play stores
 * every call's effect, and a player gets one play per local date.
 */
export class PlayService {
  private readonly now: () => Date;

  constructor(
    private readonly cases: CaseStore,
    private readonly store: Store,
    options: PlayServiceOptions = {},
  ) {
    this.now = options.now ?? (() => new Date());
  }

  /** The server's UTC date, the default when a client sends none. */
  today(): string {
    return this.now().toISOString().slice(0, 10);
  }

  /**
   * Time zones run from UTC-12 to UTC+14, so a real local date is never more
   * than a day from the server's UTC date. Anything else is someone reaching
   * for another day's case.
   */
  private checkDate(date: string): void {
    if (!isLocalDate(date, this.today())) {
      throw new PlayError(400, 'date must be your local date');
    }
  }

  /** Today's play for this player: the existing one, or a new one. */
  async start(
    playerId: string,
    date: string,
  ): Promise<{ caseData: Case; play: PlayRecord; progress: Progress }> {
    this.checkDate(date);
    let play = await this.store.findPlay(playerId, date);
    if (!play) {
      // The ±1 day window would otherwise let one sitting play yesterday,
      // today and tomorrow. Dates only move forward for a player.
      const latest = await this.store.latestPlayDate(playerId);
      if (latest && date < latest) {
        throw new PlayError(409, 'You have already played a later day');
      }
      const caseData = await this.cases.forDate(date);
      play = await this.store.createPlay({ id: randomUUID(), playerId, caseId: caseData.id, date });
    }
    const caseData = await this.cases.get(play.caseId);
    if (!caseData) throw new PlayError(404, 'Unknown case');
    return { caseData, play, progress: progressOf(play, caseData) };
  }

  async call(
    playerId: string | undefined,
    playId: string,
    answer: string,
    flipped: CardType[],
  ): Promise<CallOutcome> {
    const play = playerId ? await this.store.getPlay(playId) : undefined;
    // Someone else's play looks the same as a missing one.
    if (!play || play.playerId !== playerId) throw new PlayError(404, 'Unknown play');
    if (play.finishedAt) throw new PlayError(409, 'This case is already over');
    const caseData = await this.cases.get(play.caseId);
    if (!caseData) throw new PlayError(404, 'Unknown case');

    const verdict = judgeAnswer(caseData, answer, diagnoses);
    const next: PlayRecord = { ...play };
    if (verdict === 'wrong') next.wrong += 1;
    if (verdict === 'nearMiss') next.nearMisses += 1;

    const over = verdict === 'correct' || next.wrong >= MAX_WRONG_CALLS;
    if (over) {
      const points = score({
        flipped: new Set(flipped).size,
        wrong: next.wrong,
        nearMisses: next.nearMisses,
      });
      next.finishedAt = this.now();
      next.solved = verdict === 'correct';
      next.flipped = new Set(flipped).size;
      next.score = points;
      next.label = resultLabel(points);
    }

    const saved = await this.store.savePlay(next);
    if (!saved) throw new PlayError(409, 'Another call on this case landed first; try again');
    return over ? { verdict, debrief: debriefOf(saved, caseData) } : { verdict };
  }

  /** Lifetime stats and streaks, with [date] as the player's today. */
  async stats(playerId: string | undefined, date: string): Promise<PlayerStats> {
    this.checkDate(date);
    const plays = playerId ? await this.store.finishedPlays(playerId) : [];
    const labels: Record<string, number> = {};
    let solved = 0;
    let total = 0;
    for (const play of plays) {
      if (play.solved) solved += 1;
      total += play.score ?? 0;
      if (play.label) labels[play.label] = (labels[play.label] ?? 0) + 1;
    }
    const played = plays.length;
    return {
      played,
      solved,
      solveRate: played === 0 ? 0 : Math.round((100 * solved) / played),
      averageScore: played === 0 ? 0 : Math.round(total / played),
      labels,
      streak: computeStreaks(
        plays.map((play) => play.date),
        date,
      ),
      lastPlayed: plays.at(-1)?.date ?? null,
    };
  }
}

/**
 * Whether [date] can be a player's local date when the server's UTC date is
 * [serverToday]: a real day no more than one day either side of it.
 */
export function isLocalDate(date: string, serverToday: string): boolean {
  return isRealDate(date) && Math.abs(dayNumber(date) - dayNumber(serverToday)) <= 1;
}

/** YYYY-MM-DD naming a real day: 2026-02-30 is refused, not rolled into March. */
function isRealDate(date: string): boolean {
  const day = dayNumber(date);
  return !Number.isNaN(day) && new Date(day * 86_400_000).toISOString().slice(0, 10) === date;
}

function debriefOf(play: PlayRecord, caseData: Case): Debrief | undefined {
  if (!play.finishedAt) return undefined;
  return {
    diagnosis: caseData.diagnosis,
    pearl: caseData.pearl,
    author: caseData.author,
    score: play.score ?? 0,
    label: play.label ?? resultLabel(play.score ?? 0),
  };
}

function progressOf(play: PlayRecord, caseData: Case): Progress {
  const debrief = debriefOf(play, caseData);
  return {
    wrong: play.wrong,
    nearMisses: play.nearMisses,
    finished: play.finishedAt !== null,
    ...(debrief && { debrief }),
  };
}
