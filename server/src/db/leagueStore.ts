/**
 * Leagues: small private boards a player starts and shares by invite link.
 * Part of the `Store` contract (see store.ts); both stores implement it and
 * store.test.ts checks them the same way.
 */

export interface LeagueRecord {
  id: string;
  /** The invite code in the share link. Upper case, unique. */
  code: string;
  name: string;
  ownerId: string;
  createdAt: Date;
}

export type NewLeague = Pick<LeagueRecord, 'id' | 'code' | 'name' | 'ownerId'>;

/** One of a player's leagues, as their list shows it. */
export interface PlayerLeague extends LeagueRecord {
  members: number;
  /** The name this player goes by in the league. */
  displayName: string;
}

/** A member's totals over a range of dates. Members with no plays have zeros. */
export interface LeagueTotal {
  playerId: string;
  displayName: string;
  played: number;
  solved: number;
  score: number;
}

export interface LeagueStore {
  /**
   * Inserts a league with its owner as the first member. Returns undefined,
   * changing nothing, when the code is taken.
   */
  createLeague(league: NewLeague, ownerName: string): Promise<LeagueRecord | undefined>;
  findLeague(code: string): Promise<LeagueRecord | undefined>;
  memberCount(leagueId: string): Promise<number>;
  isMember(leagueId: string, playerId: string): Promise<boolean>;
  /** Adds the player, or renames them if they are already in. */
  joinLeague(leagueId: string, playerId: string, displayName: string): Promise<void>;
  /** Removes the player; the league goes with its last member. */
  leaveLeague(leagueId: string, playerId: string): Promise<void>;
  /** The player's leagues, newest joined first. */
  playerLeagues(playerId: string): Promise<PlayerLeague[]>;
  /**
   * Every member's finished plays summed between [from] and [to] inclusive
   * (YYYY-MM-DD); a null [from] means since the beginning.
   */
  leagueTotals(leagueId: string, from: string | null, to: string): Promise<LeagueTotal[]>;
}
