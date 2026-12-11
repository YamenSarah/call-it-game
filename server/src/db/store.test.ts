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

    it('keeps a player avatar', async () => {
      const id = await store.createPlayer();
      expect(await store.getAvatar(id)).toBeUndefined();
      await store.setAvatar(id, 'doctor_3');
      expect(await store.getAvatar(id)).toBe('doctor_3');
      await store.setAvatar(id, 'doctor_5');
      expect(await store.getAvatar(id)).toBe('doctor_5');
      expect(await store.getAvatar('not-a-uuid')).toBeUndefined();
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

    async function finish(playerId: string, date: string, score: number, solved = true) {
      const play = await newPlay(playerId, date);
      await store.savePlay({
        ...play,
        finishedAt: new Date(`${date}T10:00:00Z`),
        solved,
        flipped: 2,
        score,
        label: 'Solid workup',
      });
    }

    const limits = { leaguesPerPlayer: 3, membersPerLeague: 3 };

    async function newLeague(code: string, ownerId: string, ownerName = 'Sam') {
      const created = await store.createLeague(
        { id: randomUUID(), code, name: code, ownerId },
        ownerName,
        limits,
      );
      if (created.outcome !== 'created') throw new Error(created.outcome);
      return created.league;
    }

    describe('leagues', () => {
      it('creates a league with its owner in it and refuses a taken code', async () => {
        const owner = await store.createPlayer();
        const league = await newLeague('ABC234', owner);
        expect(league).toMatchObject({ code: 'ABC234', name: 'ABC234', ownerId: owner });
        expect(await store.findLeague('ABC234')).toEqual(league);
        expect(await store.findLeague('ZZZ999')).toBeUndefined();
        expect(await store.isMember(league.id, owner)).toBe(true);
        expect(await store.memberCount(league.id)).toBe(1);

        const other = await store.createPlayer();
        const clash = await store.createLeague(
          { id: randomUUID(), code: 'ABC234', name: 'Other', ownerId: other },
          'Lee',
          limits,
        );
        expect(clash).toEqual({ outcome: 'codeTaken' });
        expect(await store.playerLeagues(other)).toEqual([]);
      });

      it('joins, renames on a second join, lists and leaves', async () => {
        const owner = await store.createPlayer();
        const league = await newLeague('JOIN22', owner);
        const guest = await store.createPlayer();
        expect(await store.joinLeague(league.id, guest, 'Lee', limits)).toBe('joined');
        expect(await store.joinLeague(league.id, guest, 'Lee K', limits)).toBe('renamed');
        expect(await store.memberCount(league.id)).toBe(2);
        expect(await store.playerLeagues(guest)).toEqual([
          { ...league, members: 2, displayName: 'Lee K' },
        ]);

        await store.leaveLeague(league.id, guest);
        expect(await store.isMember(league.id, guest)).toBe(false);
        expect(await store.findLeague('JOIN22')).toBeDefined();
        await store.leaveLeague(league.id, owner);
        expect(await store.findLeague('JOIN22')).toBeUndefined();
        expect(await store.joinLeague(league.id, guest, 'Lee', limits)).toBe('gone');
      });

      it('holds the member and league caps, even for parallel requests', async () => {
        const owner = await store.createPlayer();
        const league = await newLeague('CAPS22', owner);
        const guests = await Promise.all([1, 2, 3, 4].map(() => store.createPlayer()));
        const results = await Promise.all(
          guests.map((guest) => store.joinLeague(league.id, guest, 'G', limits)),
        );
        expect(results.filter((result) => result === 'joined')).toHaveLength(2);
        expect(results.filter((result) => result === 'full')).toHaveLength(2);
        expect(await store.memberCount(league.id)).toBe(3);

        const busy = await store.createPlayer();
        const made = await Promise.all(
          ['BUSY22', 'BUSY23', 'BUSY24', 'BUSY25'].map((code) =>
            store.createLeague({ id: randomUUID(), code, name: code, ownerId: busy }, 'B', limits),
          ),
        );
        expect(made.filter((result) => result.outcome === 'created')).toHaveLength(3);
        expect(made.filter((result) => result.outcome === 'tooManyLeagues')).toHaveLength(1);
        const fourth = await newLeague('OPEN22', owner);
        expect(await store.joinLeague(fourth.id, busy, 'B', limits)).toBe('tooManyLeagues');
      });

      it("lists the player's leagues newest joined first", async () => {
        const me = await store.createPlayer();
        await newLeague('FIRST2', me);
        await new Promise((resolve) => setTimeout(resolve, 5));
        await newLeague('SECND2', me);
        expect((await store.playerLeagues(me)).map((each) => each.code)).toEqual([
          'SECND2',
          'FIRST2',
        ]);
      });

      it('sums finished plays per member between two dates', async () => {
        const owner = await store.createPlayer();
        const league = await newLeague('SUMS22', owner);
        const guest = await store.createPlayer();
        await store.joinLeague(league.id, guest, 'Lee', limits);
        const outsider = await store.createPlayer();

        await finish(owner, '2026-11-30', 50);
        await finish(owner, '2026-12-01', 70, false);
        await finish(owner, '2026-12-02', 90);
        await newPlay(guest, '2026-12-02'); // started, not finished
        await finish(outsider, '2026-12-02', 100);

        const totals = await store.leagueTotals(league.id, '2026-12-01', '2026-12-02');
        expect(totals).toEqual([
          { playerId: owner, displayName: 'Sam', played: 2, solved: 1, score: 160 },
          { playerId: guest, displayName: 'Lee', played: 0, solved: 0, score: 0 },
        ]);
        const allTime = await store.leagueTotals(league.id, null, '2026-12-02');
        expect(allTime[0]).toMatchObject({ played: 3, score: 210 });
      });
    });
  });
}
