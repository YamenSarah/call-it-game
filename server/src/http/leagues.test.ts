import express from 'express';
import request from 'supertest';
import { beforeEach, describe, expect, it } from 'vitest';
import { MemoryStore } from '../db/memoryStore.js';
import { LeagueService, MAX_LEAGUES_PER_PLAYER } from '../leagues/leagueService.js';
import { leaguesRouter } from './leagues.js';

const TODAY = '2026-12-02';
let app: express.Express;
let store: MemoryStore;

beforeEach(() => {
  store = new MemoryStore();
  let next = 0;
  const leagues = new LeagueService(store, {
    now: () => new Date(`${TODAY}T15:00:00Z`),
    // CDE222, CDE223, ...: base 8 written in the digits 2 to 9.
    newCode: () =>
      `CDE${(next++)
        .toString(8)
        .padStart(3, '0')
        .replace(/[0-7]/g, (d) => String(Number(d) + 2))}`,
  });
  app = express();
  app.use('/api/leagues', leaguesRouter(leagues, store));
});

function guest() {
  return request.agent(app);
}

type Agent = ReturnType<typeof guest>;

async function createLeague(agent: Agent, name = 'Night float', you = 'Sam'): Promise<string> {
  const res = await agent.post('/api/leagues').send({ name, displayName: you }).expect(201);
  return (res.body as { code: string }).code;
}

/** Finishes a play for whoever holds [agent]'s cookie, straight in the store. */
async function finishPlay(agent: Agent, score: number, date = TODAY): Promise<void> {
  const res = await agent.get('/api/leagues').expect(200);
  const cookie = res.headers['set-cookie']?.[0] ?? '';
  const playerId = /callit_player=([^;]+)/.exec(cookie)?.[1];
  if (!playerId) throw new Error('no player cookie');
  const play = await store.createPlay({ id: crypto.randomUUID(), playerId, caseId: 'x', date });
  await store.savePlay({
    ...play,
    finishedAt: new Date(),
    solved: true,
    flipped: 1,
    score,
    label: 'Sharp call',
  });
}

describe('leagues API', () => {
  it('lets a brand-new guest create a league and see it in their list', async () => {
    const sam = guest();
    const res = await sam
      .post('/api/leagues')
      .send({ name: '  Night   float ', displayName: 'Sam' })
      .expect(201);
    expect(res.headers['set-cookie']?.[0]).toContain('callit_player=');
    expect(res.body).toEqual({ code: 'CDE222', name: 'Night float', members: 1, you: 'Sam' });
    const list = await sam.get('/api/leagues').expect(200);
    expect(list.body).toEqual({ leagues: [res.body] });
  });

  it('gives an empty list to a visitor without a player, without making one', async () => {
    const res = await request(app).get('/api/leagues').expect(200);
    expect(res.body).toEqual({ leagues: [] });
    expect(res.headers['set-cookie']).toBeUndefined();
  });

  it('previews an invite and lets another guest join by link code', async () => {
    const code = await createLeague(guest());
    const preview = await request(app).get(`/api/leagues/${code.toLowerCase()}`).expect(200);
    expect(preview.body).toEqual({ code, name: 'Night float', members: 1 });

    const lee = guest();
    const joined = await lee.post('/api/leagues/join').send({ code, displayName: 'Lee' });
    expect(joined.status).toBe(200);
    expect(joined.body).toEqual({ code, name: 'Night float', members: 2, you: 'Lee' });
    // Joining again only renames.
    await lee.post('/api/leagues/join').send({ code, displayName: 'Lee K' }).expect(200);
    const list = await lee.get('/api/leagues').expect(200);
    expect(list.body).toMatchObject({ leagues: [{ code, members: 2, you: 'Lee K' }] });
  });

  it('answers 404 for an unknown code and 400 for bad names', async () => {
    await request(app).get('/api/leagues/ZZZZZZ').expect(404);
    await request(app).get('/api/leagues/nope').expect(404);
    await guest()
      .post('/api/leagues/join')
      .send({ code: 'ZZZZZZ', displayName: 'Lee' })
      .expect(404);
    const res = await guest().post('/api/leagues').send({ name: '   ', displayName: 'Sam' });
    expect(res.status).toBe(400);
    expect(res.body).toEqual({ error: 'League name is empty' });
    await guest().post('/api/leagues').send({ name: 'A' }).expect(400);
  });

  it('ranks members on the day, week and all-time boards', async () => {
    const sam = guest();
    const code = await createLeague(sam);
    const lee = guest();
    await lee.post('/api/leagues/join').send({ code, displayName: 'Lee' }).expect(200);
    const kim = guest();
    await kim.post('/api/leagues/join').send({ code, displayName: 'Kim' }).expect(200);

    await finishPlay(sam, 60);
    await finishPlay(lee, 90);
    await finishPlay(sam, 100, '2026-11-30'); // Monday, same week
    await finishPlay(lee, 100, '2026-11-25'); // last week

    const board = async (period: string) =>
      (await sam.get(`/api/leagues/${code}/board?period=${period}&date=${TODAY}`).expect(200))
        .body as { rows: { rank: number; name: string; score: number; you: boolean }[] };

    const day = await board('day');
    expect(day).toMatchObject({ period: 'day', from: TODAY, to: TODAY });
    expect(day.rows.map((row) => [row.rank, row.name, row.score, row.you])).toEqual([
      [1, 'Lee', 90, false],
      [2, 'Sam', 60, true],
      [3, 'Kim', 0, false],
    ]);
    const week = await board('week');
    expect(week).toMatchObject({ from: '2026-11-30' });
    expect(week.rows.map((row) => [row.name, row.score])).toEqual([
      ['Sam', 160],
      ['Lee', 90],
      ['Kim', 0],
    ]);
    const all = await board('all');
    expect(all).toMatchObject({ from: null });
    expect(all.rows.map((row) => [row.name, row.score])).toEqual([
      ['Lee', 190],
      ['Sam', 160],
      ['Kim', 0],
    ]);
    expect(JSON.stringify(all)).not.toMatch(/playerId/);
  });

  it('keeps the board to members and checks the date', async () => {
    const sam = guest();
    const code = await createLeague(sam);
    await request(app).get(`/api/leagues/${code}/board?date=${TODAY}`).expect(404);
    await sam.get(`/api/leagues/${code}/board?date=2026-11-20`).expect(400);
    await sam.get(`/api/leagues/${code}/board?period=year&date=${TODAY}`).expect(400);
    await sam.get(`/api/leagues/${code}/board?date=${TODAY}`).expect(200);
  });

  it('leaves a league, and the league goes with its last member', async () => {
    const sam = guest();
    const code = await createLeague(sam);
    const lee = guest();
    await lee.post('/api/leagues/join').send({ code, displayName: 'Lee' }).expect(200);
    await lee.delete(`/api/leagues/${code}/membership`).expect(204);
    await lee.get(`/api/leagues/${code}/board?date=${TODAY}`).expect(404);
    await lee.delete(`/api/leagues/${code}/membership`).expect(404);
    await sam.delete(`/api/leagues/${code}/membership`).expect(204);
    await request(app).get(`/api/leagues/${code}`).expect(404);
  });

  it('caps how many leagues one player can be in', async () => {
    const sam = guest();
    for (let i = 0; i < MAX_LEAGUES_PER_PLAYER; i += 1) await createLeague(sam, `L${i}`);
    const res = await sam.post('/api/leagues').send({ name: 'One more', displayName: 'Sam' });
    expect(res.status).toBe(409);
  });
});
