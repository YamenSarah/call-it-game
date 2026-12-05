/**
 * Career rank (GDD, "Progression"): every finished case adds its score as
 * XP, and XP climbs a medical-career ladder. Each rank has its own office.
 * Pure functions, no I/O.
 */

export interface Rank {
  id: string;
  name: string;
  /** XP needed to reach this rank. */
  xp: number;
  /** The room this rank works from (GDD, "The office"). */
  office: string;
}

const firstRank: Rank = { id: 'ms3', name: 'MS3', xp: 0, office: 'Student workroom' };

/** The ladder, lowest first. At a typical 70 XP a day Intern takes about two weeks. */
export const ranks: readonly Rank[] = [
  firstRank,
  { id: 'intern', name: 'Intern', xp: 1_000, office: 'Intern workroom' },
  { id: 'resident', name: 'Resident', xp: 3_000, office: 'Call room' },
  { id: 'senior', name: 'Senior Resident', xp: 6_000, office: 'Team room' },
  { id: 'chief', name: 'Chief Resident', xp: 10_000, office: 'Chief’s office' },
  { id: 'attending', name: 'Attending', xp: 16_000, office: 'Your own office' },
  { id: 'head', name: 'Department Head', xp: 25_000, office: 'The corner office' },
];

export interface Career {
  xp: number;
  rank: Rank;
  /** The next rank up, or null at the top of the ladder. */
  next: Rank | null;
}

export function rankFor(xp: number): Rank {
  return ranks.findLast((rank) => xp >= rank.xp) ?? firstRank;
}

export function careerFor(xp: number): Career {
  const rank = rankFor(xp);
  const next = ranks[ranks.indexOf(rank) + 1] ?? null;
  return { xp, rank, next };
}

/** XP is the sum of finished cases' scores. */
export function xpOf(scores: readonly (number | null)[]): number {
  return scores.reduce<number>((total, points) => total + Math.max(0, points ?? 0), 0);
}
