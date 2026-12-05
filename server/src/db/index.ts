import { MemoryStore } from './memoryStore.js';
import { PostgresStore } from './postgresStore.js';
import type { Store } from './store.js';

export type { NewPlay, PlayRecord, Store } from './store.js';
export type { LeagueRecord, LeagueTotal, NewLeague, PlayerLeague } from './leagueStore.js';

/**
 * Postgres when DATABASE_URL is set, otherwise memory. Memory loses every play
 * on restart, so production must set DATABASE_URL; we log loudly if it does not.
 */
export async function createStore(databaseUrl = process.env.DATABASE_URL): Promise<Store> {
  if (databaseUrl) return PostgresStore.connect(databaseUrl);
  if (process.env.NODE_ENV === 'production') {
    console.warn('DATABASE_URL is not set: plays are kept in memory and lost on restart.');
  }
  return new MemoryStore();
}
