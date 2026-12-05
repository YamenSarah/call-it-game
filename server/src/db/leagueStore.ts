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

/** Caps a store enforces atomically, so parallel requests cannot pass them. */
export interface LeagueLimits {
  /** Leagues one player may be in. */
  leaguesPerPlayer: number;
  /** Members one league may have. */
  membersPerLeague: number;
}

/** What creating a league did. */
export type CreateResult =
  { outcome: 'created'; league: LeagueRecord } | { outcome: 'codeTaken' | 'tooManyLeagues' };

/** What joining did. `renamed`: the player was already in and only got a new name. */
export type JoinResult = 'joined' | 'renamed' | 'full' | 'tooManyLeagues' | 'gone';

export interface LeagueStore {
  /**
   * Inserts a league with its owner as the first member, unless the code is
   * taken or the owner is already in as many leagues as [limits] allow.
   */
  createLeague(league: NewLeague, ownerName: string, limits: LeagueLimits): Promise<CreateResult>;
  findLeague(code: string): Promise<LeagueRecord | undefined>;
  memberCount(leagueId: string): Promise<number>;
  isMember(leagueId: string, playerId: string): Promise<boolean>;
  /** Adds the player within [limits], or renames them if they are already in. */
  joinLeague(
    leagueId: string,
    playerId: string,
    displayName: string,
    limits: LeagueLimits,
  ): Promise<JoinResult>;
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
