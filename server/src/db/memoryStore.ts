import { randomUUID } from 'node:crypto';
import type {
  CreateResult,
  JoinResult,
  LeagueLimits,
  LeagueRecord,
  LeagueTotal,
  NewLeague,
  PlayerLeague,
} from './leagueStore.js';
import { newPlayRecord, type NewPlay, type PlayRecord, type Store } from './store.js';

interface Membership {
  leagueId: string;
  playerId: string;
  displayName: string;
  joinedAt: Date;
}

/** Keeps everything in process memory. Used by tests and when DATABASE_URL is unset. */
export class MemoryStore implements Store {
  private readonly players = new Set<string>();
  private readonly avatars = new Map<string, string>();
  private readonly plays = new Map<string, PlayRecord>();
  private readonly leagues = new Map<string, LeagueRecord>();
  private memberships: Membership[] = [];
  /** Keeps join order stable when two joins land in the same millisecond. */
  private joinCount = 0;

  createPlayer(): Promise<string> {
    const id = randomUUID();
    this.players.add(id);
    return Promise.resolve(id);
  }

  playerExists(id: string): Promise<boolean> {
    return Promise.resolve(this.players.has(id));
  }

  getAvatar(playerId: string): Promise<string | undefined> {
    return Promise.resolve(this.avatars.get(playerId));
  }

  setAvatar(playerId: string, avatar: string): Promise<void> {
    if (this.players.has(playerId)) this.avatars.set(playerId, avatar);
    return Promise.resolve();
  }

  getPlay(id: string): Promise<PlayRecord | undefined> {
    const play = this.plays.get(id);
    return Promise.resolve(play && { ...play });
  }

  findPlay(playerId: string, date: string): Promise<PlayRecord | undefined> {
    for (const play of this.plays.values()) {
      if (play.playerId === playerId && play.date === date) return Promise.resolve({ ...play });
    }
    return Promise.resolve(undefined);
  }

  createPlay(play: NewPlay): Promise<PlayRecord> {
    if (!this.players.has(play.playerId)) {
      return Promise.reject(new Error(`Unknown player ${play.playerId}`));
    }
    // Check and insert without awaiting in between, like the unique index does.
    for (const existing of this.plays.values()) {
      if (existing.playerId === play.playerId && existing.date === play.date) {
        return Promise.resolve({ ...existing });
      }
    }
    const record = newPlayRecord(play, new Date());
    this.plays.set(record.id, record);
    return Promise.resolve({ ...record });
  }

  savePlay(play: PlayRecord): Promise<PlayRecord | undefined> {
    const current = this.plays.get(play.id);
    if (current?.version !== play.version) return Promise.resolve(undefined);
    const saved = { ...play, version: play.version + 1 };
    this.plays.set(play.id, saved);
    return Promise.resolve({ ...saved });
  }

  latestPlayDate(playerId: string): Promise<string | undefined> {
    let latest: string | undefined;
    for (const play of this.plays.values()) {
      if (play.playerId === playerId && (!latest || play.date > latest)) latest = play.date;
    }
    return Promise.resolve(latest);
  }

  finishedPlays(playerId: string): Promise<PlayRecord[]> {
    const plays = [...this.plays.values()]
      .filter((play) => play.playerId === playerId && play.finishedAt !== null)
      .sort((a, b) => a.date.localeCompare(b.date))
      .map((play) => ({ ...play }));
    return Promise.resolve(plays);
  }

  createLeague(league: NewLeague, ownerName: string, limits: LeagueLimits): Promise<CreateResult> {
    if (this.leaguesOf(league.ownerId) >= limits.leaguesPerPlayer) {
      return Promise.resolve({ outcome: 'tooManyLeagues' });
    }
    for (const existing of this.leagues.values()) {
      if (existing.code === league.code) return Promise.resolve({ outcome: 'codeTaken' });
    }
    const record: LeagueRecord = { ...league, createdAt: new Date() };
    this.leagues.set(record.id, record);
    this.addMember(record.id, league.ownerId, ownerName);
    return Promise.resolve({ outcome: 'created', league: { ...record } });
  }

  findLeague(code: string): Promise<LeagueRecord | undefined> {
    for (const league of this.leagues.values()) {
      if (league.code === code) return Promise.resolve({ ...league });
    }
    return Promise.resolve(undefined);
  }

  memberCount(leagueId: string): Promise<number> {
    return Promise.resolve(this.membersOf(leagueId).length);
  }

  isMember(leagueId: string, playerId: string): Promise<boolean> {
    return Promise.resolve(this.membership(leagueId, playerId) !== undefined);
  }

  joinLeague(
    leagueId: string,
    playerId: string,
    displayName: string,
    limits: LeagueLimits,
  ): Promise<JoinResult> {
    if (!this.leagues.has(leagueId)) return Promise.resolve('gone');
    const existing = this.membership(leagueId, playerId);
    if (existing) {
      existing.displayName = displayName;
      return Promise.resolve('renamed');
    }
    if (this.membersOf(leagueId).length >= limits.membersPerLeague) {
      return Promise.resolve('full');
    }
    if (this.leaguesOf(playerId) >= limits.leaguesPerPlayer) {
      return Promise.resolve('tooManyLeagues');
    }
    this.addMember(leagueId, playerId, displayName);
    return Promise.resolve('joined');
  }

  leaveLeague(leagueId: string, playerId: string): Promise<void> {
    this.memberships = this.memberships.filter(
      (each) => !(each.leagueId === leagueId && each.playerId === playerId),
    );
    if (this.membersOf(leagueId).length === 0) this.leagues.delete(leagueId);
    return Promise.resolve();
  }

  playerLeagues(playerId: string): Promise<PlayerLeague[]> {
    const mine = this.memberships
      .filter((each) => each.playerId === playerId)
      .sort((a, b) => b.joinedAt.getTime() - a.joinedAt.getTime());
    const leagues: PlayerLeague[] = [];
    for (const membership of mine) {
      const league = this.leagues.get(membership.leagueId);
      if (!league) continue;
      leagues.push({
        ...league,
        members: this.membersOf(league.id).length,
        displayName: membership.displayName,
      });
    }
    return Promise.resolve(leagues);
  }

  leagueTotals(leagueId: string, from: string | null, to: string): Promise<LeagueTotal[]> {
    const totals = this.membersOf(leagueId).map((member) => {
      const total: LeagueTotal = {
        playerId: member.playerId,
        displayName: member.displayName,
        played: 0,
        solved: 0,
        score: 0,
      };
      for (const play of this.plays.values()) {
        if (play.playerId !== member.playerId || play.finishedAt === null) continue;
        if ((from !== null && play.date < from) || play.date > to) continue;
        total.played += 1;
        if (play.solved) total.solved += 1;
        total.score += play.score ?? 0;
      }
      return total;
    });
    return Promise.resolve(totals);
  }

  private leaguesOf(playerId: string): number {
    return this.memberships.filter((each) => each.playerId === playerId).length;
  }

  private membersOf(leagueId: string): Membership[] {
    return this.memberships.filter((each) => each.leagueId === leagueId);
  }

  private membership(leagueId: string, playerId: string): Membership | undefined {
    return this.memberships.find(
      (each) => each.leagueId === leagueId && each.playerId === playerId,
    );
  }

  private addMember(leagueId: string, playerId: string, displayName: string): void {
    this.joinCount += 1;
    this.memberships.push({
      leagueId,
      playerId,
      displayName,
      joinedAt: new Date(Date.now() + this.joinCount),
    });
  }

  close(): Promise<void> {
    return Promise.resolve();
  }
}
