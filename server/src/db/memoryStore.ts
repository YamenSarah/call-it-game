import { randomUUID } from 'node:crypto';
import { newPlayRecord, type NewPlay, type PlayRecord, type Store } from './store.js';

/** Keeps everything in process memory. Used by tests and when DATABASE_URL is unset. */
export class MemoryStore implements Store {
  private readonly players = new Set<string>();
  private readonly plays = new Map<string, PlayRecord>();

  createPlayer(): Promise<string> {
    const id = randomUUID();
    this.players.add(id);
    return Promise.resolve(id);
  }

  playerExists(id: string): Promise<boolean> {
    return Promise.resolve(this.players.has(id));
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

  close(): Promise<void> {
    return Promise.resolve();
  }
}
