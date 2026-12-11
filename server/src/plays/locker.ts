/**
 * The locker (GDD, "Habit systems"): the specialty stamp card and the
 * achievements. Rewards are craft and status, never pressure. Pure functions
 * over a player's finished plays, no I/O.
 */

export interface Stamp {
  id: string;
  name: string;
}

/** The stamp card: 12 specialties, roughly the GDD's daily case mix. Names are short to fit a stamp. */
export const stamps: readonly Stamp[] = [
  { id: 'emergency', name: 'Emergency' },
  { id: 'internal', name: 'Internal' },
  { id: 'cardiology', name: 'Cardiology' },
  { id: 'pulmonology', name: 'Pulmonary' },
  { id: 'gastro', name: 'GI' },
  { id: 'endocrine', name: 'Endocrine' },
  { id: 'neurology', name: 'Neurology' },
  { id: 'infectious', name: 'Infectious' },
  { id: 'surgery', name: 'Surgery' },
  { id: 'obgyn', name: 'OB/GYN' },
  { id: 'pediatrics', name: 'Pediatrics' },
  { id: 'psychiatry', name: 'Psychiatry' },
];

/**
 * A case's `specialty` (as authored) to its stamp. Specialties without a
 * stamp of their own count for internal medicine. Every case in
 * shared/cases must be listed here (sharedCases.test.ts checks), so a new
 * specialty is a deliberate choice.
 */
export const stampOfSpecialty: Readonly<Record<string, string>> = {
  emergency: 'emergency',
  'emergency medicine': 'emergency',
  'internal medicine': 'internal',
  hematology: 'internal',
  rheumatology: 'internal',
  nephrology: 'internal',
  dermatology: 'internal',
  oncology: 'internal',
  cardiology: 'cardiology',
  pulmonology: 'pulmonology',
  gastroenterology: 'gastro',
  endocrinology: 'endocrine',
  neurology: 'neurology',
  'infectious disease': 'infectious',
  surgery: 'surgery',
  'obstetrics and gynecology': 'obgyn',
  pediatrics: 'pediatrics',
  psychiatry: 'psychiatry',
};

export function stampFor(specialty: string): Stamp {
  const id = stampOfSpecialty[specialty.toLowerCase()] ?? 'internal';
  return stamps.find((stamp) => stamp.id === id) ?? { id: 'internal', name: 'Internal' };
}

/** What the locker needs to know about one finished play. */
export interface LockerPlay {
  date: string;
  solved: boolean;
  flipped: number;
  wrong: number;
  label: string;
  specialty: string;
  difficulty: 'horse' | 'zebra';
}

export interface Achievement {
  id: string;
  name: string;
  /** What earns it, written for the player. */
  goal: string;
  target: number;
  /** Progress toward [target], capped at it. */
  progress: number;
  earned: boolean;
}

export interface Locker {
  /** The whole card; a stamp is earned by solving a case of its specialty. */
  stamps: (Stamp & { earned: boolean })[];
  achievements: Achievement[];
}

interface AchievementRule {
  id: string;
  name: string;
  goal: string;
  target: number;
  count: (plays: readonly LockerPlay[], bestStreak: number, stampCount: number) => number;
}

/** In the order the locker lists them: the first ones come early. */
export const achievementRules: readonly AchievementRule[] = [
  {
    id: 'first_shift',
    name: 'First shift',
    goal: 'Finish your first case',
    target: 1,
    count: (plays) => plays.length,
  },
  {
    id: 'clean_call',
    name: 'Clean call',
    goal: 'Call it right after ordering only the check that settles it',
    target: 1,
    count: (plays) => plays.filter(isCleanCall).length,
  },
  {
    id: 'full_week',
    name: 'Full week',
    goal: 'Reach a 7-shift streak',
    target: 7,
    count: (_, bestStreak) => bestStreak,
  },
  {
    id: 'steady_hands',
    name: 'Steady hands',
    goal: 'Solve 5 cases in a row without a wrong call',
    target: 5,
    count: (plays) => bestRun(plays, (play) => play.solved && play.wrong === 0),
  },
  {
    id: 'sharp_eye',
    name: 'Sharp eye',
    goal: 'Earn 10 Sharp calls',
    target: 10,
    count: (plays) => plays.filter((play) => play.label === 'Sharp call').length,
  },
  {
    id: 'zebra_hunter',
    name: 'Zebra hunter',
    goal: 'Solve 5 rare (zebra) cases',
    target: 5,
    count: (plays) => plays.filter((play) => play.solved && play.difficulty === 'zebra').length,
  },
  {
    id: 'month_of_shifts',
    name: 'Month of shifts',
    goal: 'Reach a 30-shift streak',
    target: 30,
    count: (_, bestStreak) => bestStreak,
  },
  {
    id: 'stamp_collector',
    name: 'Stamp collector',
    goal: `Fill all ${stamps.length} specialty stamps`,
    target: stamps.length,
    count: (_, __, stampCount) => stampCount,
  },
  {
    id: 'hundred_cases',
    name: 'Hundred cases',
    goal: 'Finish 100 cases',
    target: 100,
    count: (plays) => plays.length,
  },
];

/** The day plays started recording lucky guesses (deciding checks). */
export const DECIDING_CHECKS_SINCE = '2026-12-06';

/**
 * A right call with one card that settled it. Before deciding checks a
 * right call with no cards earned it, and those plays still count; a
 * one-card solve from then may not have flipped the deciding check, so it
 * doesn't.
 */
function isCleanCall(play: LockerPlay): boolean {
  if (!play.solved) return false;
  if (play.date < DECIDING_CHECKS_SINCE) return play.flipped === 0;
  return play.flipped === 1 && play.label !== 'Lucky guess';
}

/** The longest run of consecutive plays (by date) that pass [test]. */
function bestRun(plays: readonly LockerPlay[], test: (play: LockerPlay) => boolean): number {
  let best = 0;
  let run = 0;
  for (const play of plays) {
    run = test(play) ? run + 1 : 0;
    best = Math.max(best, run);
  }
  return best;
}

/** [plays] oldest first; [bestStreak] the best shift streak over them. */
export function lockerOf(plays: readonly LockerPlay[], bestStreak: number): Locker {
  const earned = new Set(
    plays.filter((play) => play.solved).map((play) => stampFor(play.specialty).id),
  );
  return {
    stamps: stamps.map((stamp) => ({ ...stamp, earned: earned.has(stamp.id) })),
    achievements: achievementRules.map((rule) => {
      const progress = Math.min(rule.target, rule.count(plays, bestStreak, earned.size));
      return {
        id: rule.id,
        name: rule.name,
        goal: rule.goal,
        target: rule.target,
        progress,
        earned: progress >= rule.target,
      };
    }),
  };
}

/** What one play added to the locker, for its debrief. */
export interface LockerGain {
  /** The stamp this case counts for, and whether it was new. */
  stamp: Stamp & { isNew: boolean };
  /** Achievements this case earned. */
  unlocked: { id: string; name: string }[];
}

export function lockerGain(before: Locker, after: Locker, specialty: string): LockerGain {
  const stamp = stampFor(specialty);
  const has = (locker: Locker) => locker.stamps.some((s) => s.id === stamp.id && s.earned);
  const had = new Set(before.achievements.filter((a) => a.earned).map((a) => a.id));
  return {
    stamp: { ...stamp, isNew: has(after) && !has(before) },
    unlocked: after.achievements
      .filter((achievement) => achievement.earned && !had.has(achievement.id))
      .map(({ id, name }) => ({ id, name })),
  };
}
