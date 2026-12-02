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
import { diagnoses } from '../diagnoses/diagnosisList.js';

/** One player's attempt at one case. The server is the only judge. */
export interface Play {
  id: string;
  caseId: string;
  startedAt: number;
  wrong: number;
  nearMisses: number;
  finished: boolean;
}

export interface CallOutcome {
  verdict: Verdict;
  /** Present once the case is over. */
  debrief?: {
    diagnosis: string;
    pearl: string;
    author: string;
    score: number;
    label: string;
  };
}

export class PlayError extends Error {
  constructor(
    readonly status: 404 | 409,
    message: string,
  ) {
    super(message);
  }
}

/**
 * Tracks plays in memory. Fine for one process and the MVP; a Postgres-backed
 * version keeps the same methods when accounts and stats arrive.
 */
export class PlayService {
  private readonly plays = new Map<string, Play>();

  constructor(private readonly cases: CaseStore) {}

  async start(date: string): Promise<{ caseData: Case; play: Play }> {
    const caseData = await this.cases.forDate(date);
    const play: Play = {
      id: randomUUID(),
      caseId: caseData.id,
      startedAt: Date.now(),
      wrong: 0,
      nearMisses: 0,
      finished: false,
    };
    this.plays.set(play.id, play);
    return { caseData, play };
  }

  async call(playId: string, answer: string, flipped: CardType[]): Promise<CallOutcome> {
    const play = this.plays.get(playId);
    if (!play) throw new PlayError(404, 'Unknown play');
    if (play.finished) throw new PlayError(409, 'This case is already over');
    const caseData = await this.cases.get(play.caseId);
    if (!caseData) throw new PlayError(404, 'Unknown case');

    const verdict = judgeAnswer(caseData, answer, diagnoses);
    if (verdict === 'wrong') play.wrong += 1;
    if (verdict === 'nearMiss') play.nearMisses += 1;

    const over = verdict === 'correct' || play.wrong >= MAX_WRONG_CALLS;
    if (!over) return { verdict };

    play.finished = true;
    const points = score({
      flipped: new Set(flipped).size,
      wrong: play.wrong,
      nearMisses: play.nearMisses,
    });
    return {
      verdict,
      debrief: {
        diagnosis: caseData.diagnosis,
        pearl: caseData.pearl,
        author: caseData.author,
        score: points,
        label: resultLabel(points),
      },
    };
  }
}
