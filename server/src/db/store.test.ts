import { randomUUID } from 'node:crypto';
import { afterAll, beforeEach, describe, expect, it } from 'vitest';
import { MemoryStore } from './memoryStore.js';
import { PostgresStore } from './postgresStore.js';
import type { Store } from './store.js';

/**
 * The same contract for both stores. The Postgres half runs when
 * TEST_DATABASE_URL points at a database it may empty (CI sets one).
 */
const databaseUrl = process.env.TEST_DATABASE_URL;

const factories: [string, (() => Promise<Store>) | undefined][] = [
  ['MemoryStore', () => Promise.resolve(new MemoryStore())],
  [
    'PostgresStore',
    databaseUrl
      ? async () => {
          const store = await PostgresStore.connect(databaseUrl);
          await store.truncate();
          return store;
        }
      : undefined,
  ],
];

for (const [name, factory] of factories) {
  describe.skipIf(!factory)(name, () => {
    let store: Store;
    const opened: Store[] = [];

    beforeEach(async () => {
      if (!factory) return;
      store = await factory();
      opened.push(store);
    });

    afterAll(async () => {
      await Promise.all(opened.map((each) => each.close()));
    });

    async function newPlay(playerId: string, date = '2026-12-02') {
      return store.createPlay({ id: randomUUID(), playerId, caseId: 'demo-chest-pain', date });
    }

    it('creates players and knows them again', async () => {
      const id = await store.createPlayer();
      expect(await store.playerExists(id)).toBe(true);
      expect(await store.playerExists(randomUUID())).toBe(false);
      expect(await store.playerExists('not-a-uuid')).toBe(false);
    });

    it('creates a fresh play and finds it by id and by date', async () => {
      const playerId = await store.createPlayer();
      const play = await newPlay(playerId);
      expect(play).toMatchObject({
        playerId,
        date: '2026-12-02',
        wrong: 0,
        nearMisses: 0,
        finishedAt: null,
        version: 1,
      });
      expect(await store.getPlay(play.id)).toEqual(play);
      expect(await store.findPlay(playerId, '2026-12-02')).toEqual(play);
      expect(await store.findPlay(playerId, '2026-12-03')).toBeUndefined();
      expect(await store.getPlay('nope')).toBeUndefined();
    });

    it('returns the existing play instead of a second one for the same date', async () => {
      const playerId = await store.createPlayer();
      const [first, second] = await Promise.all([newPlay(playerId), newPlay(playerId)]);
      expect(second.id).toBe(first.id);
      const other = await store.createPlayer();
      expect((await newPlay(other)).id).not.toBe(first.id);
    });

    it('saves a change once and refuses a stale save', async () => {
      const playerId = await store.createPlayer();
      const play = await newPlay(playerId);
      expect(play.cards).toEqual([]);
      const saved = await store.savePlay({ ...play, wrong: 1, cards: ['labs', 'history'] });
      expect(saved).toMatchObject({ wrong: 1, cards: ['labs', 'history'], version: 2 });
      expect(await store.savePlay({ ...play, nearMisses: 1 })).toBeUndefined();
      expect(await store.getPlay(play.id)).toMatchObject({ wrong: 1, nearMisses: 0 });
    });

    it('knows the date of the newest play', async () => {
      const playerId = await store.createPlayer();
      expect(await store.latestPlayDate(playerId)).toBeUndefined();
      await newPlay(playerId, '2026-12-02');
      await newPlay(playerId, '2026-11-30');
      expect(await store.latestPlayDate(playerId)).toBe('2026-12-02');
    });

    it('lists only finished plays, oldest first', async () => {
      const playerId = await store.createPlayer();
      const finishedAt = new Date('2026-12-02T10:00:00Z');
      for (const date of ['2026-12-02', '2026-11-30']) {
        const play = await newPlay(playerId, date);
        await store.savePlay({
          ...play,
          finishedAt,
          solved: true,
          flipped: 2,
          score: 80,
          label: 'Solid workup',
        });
      }
      await newPlay(playerId, '2026-12-01');
      const finished = await store.finishedPlays(playerId);
      expect(finished.map((play) => play.date)).toEqual(['2026-11-30', '2026-12-02']);
      expect(finished[0]).toMatchObject({
        solved: true,
        flipped: 2,
        score: 80,
        label: 'Solid workup',
        finishedAt,
      });
    });
  });
}
