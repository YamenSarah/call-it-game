import type { LeagueStore } from './leagueStore.js';

/**
 * What the server keeps between requests: guest players and their plays.
 * Two implementations share this contract (see store.test.ts): Postgres when
 * DATABASE_URL is set, memory otherwise (tests and quick local runs).
 */

/** One player's attempt at one day's case. At most one per player per date. */
export interface PlayRecord {
  id: string;
  playerId: string;
  caseId: string;
  /** The player's local calendar date, YYYY-MM-DD. */
  date: string;
  startedAt: Date;
  wrong: number;
  nearMisses: number;
  /** Set once the case is over. */
  finishedAt: Date | null;
  solved: boolean | null;
  flipped: number | null;
  score: number | null;
  label: string | null;
  /**
   * The workup so far, in order: card types flipped in flip mode
   * ("history", "labs"), catalog item ids ordered in pick mode ("labs.cbc").
   */
  cards: string[];
  /** Bumped on every save; a save with a stale version is refused. */
  version: number;
}

export type NewPlay = Pick<PlayRecord, 'id' | 'playerId' | 'caseId' | 'date'>;

export interface Store extends LeagueStore {
  /** Creates a guest player and returns its id. */
  createPlayer(): Promise<string>;
  playerExists(id: string): Promise<boolean>;
  /** The doctor the player picked to stand in for them, if they have picked one. */
  getAvatar(playerId: string): Promise<string | undefined>;
  setAvatar(playerId: string, avatar: string): Promise<void>;

  getPlay(id: string): Promise<PlayRecord | undefined>;
  findPlay(playerId: string, date: string): Promise<PlayRecord | undefined>;
  /**
   * Inserts a play, or returns the one the player already has for that date
   * (two tabs opening the case at once get the same play).
   */
  createPlay(play: NewPlay): Promise<PlayRecord>;
  /**
   * Saves a changed play if nobody saved it since it was read (same
   * `version`). Returns the saved play, or undefined when it lost the race.
   */
  savePlay(play: PlayRecord): Promise<PlayRecord | undefined>;
  /** The date of the player's newest play, finished or not. */
  latestPlayDate(playerId: string): Promise<string | undefined>;
  /** The player's finished plays, oldest date first. */
  finishedPlays(playerId: string): Promise<PlayRecord[]>;

  close(): Promise<void>;
}

export function newPlayRecord(play: NewPlay, startedAt: Date): PlayRecord {
  return {
    ...play,
    startedAt,
    wrong: 0,
    nearMisses: 0,
    finishedAt: null,
    solved: null,
    flipped: null,
    score: null,
    label: null,
    cards: [],
    version: 1,
  };
}
