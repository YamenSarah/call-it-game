import { randomUUID } from 'node:crypto';
import {
  type Case,
  type CardType,
  modeOf,
  type OrderResult,
  orderResult,
} from '../cases/caseSchema.js';
import type { CaseStore } from '../cases/caseStore.js';
import { variantOf } from '../cases/variant.js';
import {
  LUCKY_GUESS,
  MAX_WRONG_CALLS,
  isConfirmed,
  judgeAnswer,
  resultLabel,
  score,
  type Verdict,
  withinBudget,
  workupCost,
} from '../cases/scoring.js';
import { workupCatalog } from '../cases/workupCatalog.js';
import type { PlayRecord, Store } from '../db/store.js';
import { diagnoses } from '../diagnoses/diagnosisList.js';
import { careerFor, xpOf, type Career } from './career.js';
import { lockerGain, lockerOf, type Locker, type LockerGain, type LockerPlay } from './locker.js';
import { computeStreaks, dayNumber, type Streaks } from './streaks.js';

export interface Debrief {
  diagnosis: string;
  pearl: string;
  author: string;
  score: number;
  label: string;
  /** Whether the right diagnosis was called (a 0 score can still be solved). */
  solved: boolean;
  /** Solved before any deciding check was flipped: half points. */
  luckyGuess: boolean;
  /**
   * What would have settled it: card labels ("ECG") in flip mode, item
   * labels ("CT abdomen") in pick mode.
   */
  decidingChecks: { type: CardType; label: string }[];
  /** Pick mode: differentials the player's workup didn't rule out. */
  notRuledOut: string[];
  /** Pick mode: labels of ordered items the case didn't need. */
  notNeeded: string[];
  /** Pick mode: workup minutes used. */
  minutes?: number;
  /** XP this case added: its score. */
  xpGained: number;
  /** The career after this case. */
  career: Career;
  /** Whether this case moved the player up a rank. */
  rankUp: boolean;
  /** The stamp this case counts for and achievements it earned. */
  locker: LockerGain;
}

export interface CallOutcome {
  verdict: Verdict;
  /** Present once the case is over. */
  debrief?: Debrief;
}

/** Where the player is in today's case, so a reload resumes instead of restarting. */
export interface Progress {
  /** Flip mode: cards flipped so far, in the order they were flipped. */
  flipped: CardType[];
  /** Pick mode: items ordered so far, in order, with their results. */
  orders: OrderResult[];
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
  career: Career;
  locker: Locker;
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
    const debrief = await this.debriefOf(play, caseData);
    return { caseData, play, progress: progressOf(play, caseData, debrief) };
  }

  async call(
    playerId: string | undefined,
    playId: string,
    answer: string,
    /** Flip mode: cards flipped. Pick mode: item ids ordered. */
    flipped: readonly string[],
  ): Promise<CallOutcome> {
    let play = await this.ownPlay(playerId, playId);
    for (let attempt = 0; ; attempt++) {
      if (play.finishedAt) throw new PlayError(409, 'This case is already over');
      const caseData = await this.cases.get(play.caseId);
      if (!caseData) throw new PlayError(404, 'Unknown case');

      const verdict = judgeAnswer(caseData, answer, diagnoses);
      const variant = variantOf(caseData, play.date);
      // Only this case's cards or the catalog's items, and no more than its
      // tokens or minutes allow.
      const cards =
        modeOf(caseData) === 'pick'
          ? withinBudget(play.cards, flipped, variant.budget)
          : union(play.cards, flipped)
              .filter((card) => (caseData.cards ?? []).some(({ type }) => type === card))
              .slice(0, variant.tokens);
      const next: PlayRecord = { ...play, cards };
      if (verdict === 'wrong') next.wrong += 1;
      if (verdict === 'nearMiss') next.nearMisses += 1;

      const over = verdict === 'correct' || next.wrong >= MAX_WRONG_CALLS;
      if (over) {
        // Every card the server saw flipped counts, so a reload can't unflip one.
        // A right call before any deciding check is a lucky guess.
        const luckyGuess = verdict === 'correct' && !isConfirmed(caseData, next.cards);
        const raw = score({
          cost: workupCost(caseData, next.cards),
          wrong: next.wrong,
          nearMisses: next.nearMisses,
          confirmed: !luckyGuess,
        });
        next.finishedAt = this.now();
        next.solved = verdict === 'correct';
        // Cards used: in pick mode, the cards anything was ordered from.
        next.flipped =
          modeOf(caseData) === 'pick'
            ? new Set(next.cards.map((id) => workupCatalog.get(id)?.card)).size
            : next.cards.length;
        // Zebra Friday pays 1.5x; the label still reads the raw score.
        next.score = Math.round(raw * variant.multiplier);
        next.label = resultLabel(raw, { luckyGuess });
      }

      const saved = await this.store.savePlay(next);
      if (saved) {
        return over ? { verdict, debrief: await this.debriefOf(saved, caseData) } : { verdict };
      }
      // A flip landing at the same moment only adds a card: try again on top
      // of it. Another call landing first is refused, so a double tap never
      // counts twice.
      const fresh = await this.ownPlay(playerId, playId);
      const onlyFlipped =
        fresh.wrong === play.wrong && fresh.nearMisses === play.nearMisses && !fresh.finishedAt;
      if (!onlyFlipped || attempt >= 2) {
        throw new PlayError(409, 'Another call on this case landed first; try again');
      }
      play = fresh;
    }
  }

  /**
   * Records a workup card as flipped, so the score counts it even if the
   * player reloads before calling. Flipping the same card twice is a no-op.
   */
  async flip(
    playerId: string | undefined,
    playId: string,
    card: CardType,
  ): Promise<{ flipped: string[] }> {
    for (let attempt = 0; attempt < 3; attempt++) {
      const play = await this.ownPlay(playerId, playId);
      if (play.finishedAt) throw new PlayError(409, 'This case is already over');
      if (play.cards.includes(card)) return { flipped: play.cards };
      const caseData = await this.cases.get(play.caseId);
      if (!caseData) throw new PlayError(404, 'Unknown case');
      if (modeOf(caseData) === 'pick') throw new PlayError(409, 'This case has no cards to flip');
      if (play.cards.length >= variantOf(caseData, play.date).tokens) {
        throw new PlayError(409, 'No tokens left');
      }
      const saved = await this.store.savePlay({ ...play, cards: [...play.cards, card] });
      if (saved) return { flipped: saved.cards };
    }
    throw new PlayError(409, 'The case changed while flipping; try again');
  }

  /**
   * Orders workup items in a pick-mode case and returns their results.
   * Items already ordered are not charged again; an order that would pass
   * the case's minutes is refused whole.
   */
  async order(
    playerId: string | undefined,
    playId: string,
    items: readonly string[],
  ): Promise<{ orders: OrderResult[]; minutes: number }> {
    for (let attempt = 0; attempt < 3; attempt++) {
      const play = await this.ownPlay(playerId, playId);
      if (play.finishedAt) throw new PlayError(409, 'This case is already over');
      const caseData = await this.cases.get(play.caseId);
      if (!caseData) throw new PlayError(404, 'Unknown case');
      if (modeOf(caseData) !== 'pick') throw new PlayError(409, 'This case has no orders');
      const unknown = items.find((id) => !workupCatalog.has(id));
      if (unknown) throw new PlayError(400, `Unknown workup item ${unknown}`);
      const fresh = [...new Set(items)].filter((id) => !play.cards.includes(id));
      const cards = [...play.cards, ...fresh];
      if (workupCost(caseData, cards) > variantOf(caseData, play.date).budget) {
        throw new PlayError(409, 'Not enough time left for that');
      }
      const saved = fresh.length === 0 ? play : await this.store.savePlay({ ...play, cards });
      if (saved) {
        return {
          orders: orderedItems(saved.cards).map((id) => orderResult(caseData, id)),
          minutes: workupCost(caseData, saved.cards),
        };
      }
    }
    throw new PlayError(409, 'The case changed while ordering; try again');
  }

  /** The player's own play; someone else's looks the same as a missing one. */
  private async ownPlay(playerId: string | undefined, playId: string): Promise<PlayRecord> {
    const play = playerId ? await this.store.getPlay(playId) : undefined;
    if (!play || play.playerId !== playerId) throw new PlayError(404, 'Unknown play');
    return play;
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
    const streak = computeStreaks(
      plays.map((play) => play.date),
      date,
    );
    return {
      played,
      solved,
      solveRate: played === 0 ? 0 : Math.round((100 * solved) / played),
      averageScore: played === 0 ? 0 : Math.round(total / played),
      labels,
      streak,
      career: careerFor(xpOf(plays.map((play) => play.score))),
      locker: lockerOf(await this.lockerPlays(plays), streak.best),
      lastPlayed: plays.at(-1)?.date ?? null,
    };
  }

  /**
   * The debrief of a finished play, with the XP it added and the career
   * right after it. Dates only move forward for a player, so the plays up
   * to this one's date are everything they had finished by then.
   */
  private async debriefOf(play: PlayRecord, caseData: Case): Promise<Debrief | undefined> {
    if (!play.finishedAt) return undefined;
    const points = play.score ?? 0;
    const finished = await this.store.finishedPlays(play.playerId);
    const earlier = finished.filter((other) => other.date < play.date);
    const before = xpOf(earlier.map((p) => p.score));
    const after = careerFor(before + Math.max(0, points));
    const lockerAt = async (plays: PlayRecord[]) =>
      lockerOf(await this.lockerPlays(plays), bestStreakOf(plays));
    const upTo = [...earlier, play];
    return {
      diagnosis: caseData.diagnosis,
      pearl: caseData.pearl,
      author: caseData.author,
      score: points,
      label: play.label ?? resultLabel(points),
      solved: play.solved ?? false,
      luckyGuess: play.label === LUCKY_GUESS,
      ...workupDebrief(caseData, play.cards),
      xpGained: Math.max(0, points),
      career: after,
      rankUp: after.rank.id !== careerFor(before).rank.id,
      locker: lockerGain(await lockerAt(earlier), await lockerAt(upTo), caseData.specialty),
    };
  }

  /** Finished plays with their cases' specialty and difficulty. */
  private async lockerPlays(plays: readonly PlayRecord[]): Promise<LockerPlay[]> {
    const result: LockerPlay[] = [];
    for (const play of plays) {
      const caseData = await this.cases.get(play.caseId);
      result.push({
        date: play.date,
        solved: play.solved ?? false,
        flipped: play.flipped ?? 0,
        wrong: play.wrong,
        label: play.label ?? '',
        // A case retired from the repo still counts, as internal medicine.
        specialty: caseData?.specialty ?? 'internal medicine',
        difficulty: caseData?.difficulty ?? 'horse',
      });
    }
    return result;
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

/** The catalog items among a play's cards; anything else (an old card type) is skipped. */
function orderedItems(cards: readonly string[]): string[] {
  return cards.filter((id) => workupCatalog.has(id));
}

/** [a] then whatever of [b] it lacks, in order. */
function union(a: readonly string[], b: readonly string[]): string[] {
  return [...new Set([...a, ...b])];
}

/** The best shift streak over [plays], as of the newest one. */
function bestStreakOf(plays: readonly PlayRecord[]): number {
  const last = plays.at(-1);
  return last
    ? computeStreaks(
        plays.map((play) => play.date),
        last.date,
      ).best
    : 0;
}

/** The debrief's workup lines: what would have settled it, and what the workup missed or wasted. */
function workupDebrief(
  caseData: Case,
  cards: readonly string[],
): Pick<Debrief, 'decidingChecks' | 'notRuledOut' | 'notNeeded' | 'minutes'> {
  const workup = caseData.workup;
  if (!workup) {
    const checks = caseData.decidingChecks ?? [];
    return {
      decidingChecks: (caseData.cards ?? [])
        .filter((card) => checks.includes(card.type))
        .map(({ type, label }) => ({ type, label })),
      notRuledOut: [],
      notNeeded: [],
    };
  }
  const item = (id: string) => orderResult(caseData, id);
  const ordered = orderedItems(cards);
  return {
    decidingChecks: workup.decidingChecks.map((id) => ({
      type: item(id).card,
      label: item(id).label,
    })),
    notRuledOut: workup.differentials
      .filter((differential) => !differential.ruledOutBy.some((id) => ordered.includes(id)))
      .map((differential) => differential.name),
    notNeeded: ordered.filter((id) => !workup.helpful.includes(id)).map((id) => item(id).label),
    minutes: workupCost(caseData, ordered),
  };
}

function progressOf(play: PlayRecord, caseData: Case, debrief: Debrief | undefined): Progress {
  const pick = modeOf(caseData) === 'pick';
  return {
    flipped: pick ? [] : (play.cards as CardType[]),
    orders: pick ? orderedItems(play.cards).map((id) => orderResult(caseData, id)) : [],
    wrong: play.wrong,
    nearMisses: play.nearMisses,
    finished: play.finishedAt !== null,
    ...(debrief && { debrief }),
  };
}
