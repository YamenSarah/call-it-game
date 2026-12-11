import express from 'express';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import request from 'supertest';
import { beforeAll, beforeEach, describe, expect, it } from 'vitest';
import { GUEST_COOKIE } from '../auth/guest.js';
import { FileCaseStore, type CaseStore } from '../cases/caseStore.js';
import { MemoryStore } from '../db/memoryStore.js';
import { PlayService } from '../plays/playService.js';
import { apiRouter } from './api.js';

/**
 * A frozen flip-mode copy of the demo case, so these tests keep covering
 * flip mode now that the shared demo case is pick mode.
 */
const casesDir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), 'testCases');

const TODAY = '2026-12-02';
let cases: CaseStore;
let app: express.Express;
/** The server clock, as a mutable date so a test can move it. */
let now: Date;

beforeAll(async () => {
  cases = await FileCaseStore.load(casesDir);
});

beforeEach(() => {
  now = new Date(`${TODAY}T15:00:00Z`);
  const store = new MemoryStore();
  app = express();
  app.use('/api', apiRouter(new PlayService(cases, store, { now: () => now }), store));
});

/** A browser-like client that keeps the guest cookie between requests. */
function guest() {
  return request.agent(app);
}

type Agent = ReturnType<typeof guest>;

async function startPlay(agent: Agent, date = TODAY): Promise<string> {
  const res = await agent.get(`/api/cases/today?date=${date}`).expect(200);
  return (res.body as { playId: string }).playId;
}

async function solve(agent: Agent, date = TODAY): Promise<void> {
  const playId = await startPlay(agent, date);
  await agent
    .post(`/api/plays/${playId}/call`)
    .send({ answer: 'stemi', flipped: ['test'] })
    .expect(200);
}

describe('guest players', () => {
  it('sets an HttpOnly guest cookie on the first request and keeps it', async () => {
    const agent = guest();
    const first = await agent.get('/api/cases/today?date=2026-12-02').expect(200);
    const cookie = first.headers['set-cookie']?.[0] ?? '';
    expect(cookie).toMatch(new RegExp(`^${GUEST_COOKIE}=[0-9a-f-]{36}; `));
    expect(cookie).toContain('HttpOnly');
    expect(cookie).toContain('SameSite=Lax');
    expect(cookie).not.toContain('Secure');

    const second = await agent.get('/api/cases/today?date=2026-12-02').expect(200);
    expect(second.headers['set-cookie']?.[0]?.split(';')[0]).toBe(cookie.split(';')[0]);
  });

  it('marks the cookie Secure behind an HTTPS proxy', async () => {
    const res = await request(app)
      .get('/api/cases/today')
      .set('X-Forwarded-Proto', 'https')
      .expect(200);
    expect(res.headers['set-cookie']?.[0]).toContain('Secure');
  });

  it('only creates a player when a play starts', async () => {
    const stats = await request(app).get('/api/me/stats').expect(200);
    expect(stats.headers['set-cookie']).toBeUndefined();
    expect(stats.body).toMatchObject({ played: 0 });
    const call = await request(app)
      .post('/api/plays/nope/call')
      .send({ answer: 'x', flipped: [] })
      .expect(404);
    expect(call.headers['set-cookie']).toBeUndefined();
  });

  it('replaces an unknown or malformed cookie with a new guest', async () => {
    for (const value of ['00000000-0000-4000-8000-000000000000', 'garbage', '%E0%A4%A']) {
      const res = await request(app)
        .get('/api/cases/today')
        .set('Cookie', `${GUEST_COOKIE}=${value}`)
        .expect(200);
      const cookie = res.headers['set-cookie']?.[0] ?? '';
      expect(cookie).toMatch(new RegExp(`^${GUEST_COOKIE}=[0-9a-f-]{36}; `));
      expect(cookie).not.toContain(value);
    }
  });
});

describe('GET /api/cases/today', () => {
  it('returns the case without answers, diagnosis, pearl or key clues', async () => {
    const res = await guest().get('/api/cases/today?date=2026-12-02').expect(200);
    const body = JSON.stringify(res.body);
    expect(res.body).toMatchObject({
      id: 'demo-chest-pain',
      tokens: 5,
      patient: 'older_man',
      symptoms: ['heart'],
      progress: { wrong: 0, nearMisses: 0, finished: false },
    });
    expect(body).not.toMatch(
      /accepted|nearMiss"|diagnosis|pearl|keyClue|decidingChecks|luckyGuess|STEMI/,
    );
  });

  it('gives a player one play per date and resumes it', async () => {
    const agent = guest();
    const playId = await startPlay(agent);
    await agent.post(`/api/plays/${playId}/call`).send({ answer: 'pneumonia', flipped: [] });
    const again = await agent.get('/api/cases/today?date=2026-12-02').expect(200);
    expect(again.body).toMatchObject({ playId, progress: { wrong: 1, finished: false } });
    expect(await startPlay(guest())).not.toBe(playId);
  });

  it('returns the debrief instead of a new play once today is over', async () => {
    const agent = guest();
    await solve(agent);
    const res = await agent.get('/api/cases/today?date=2026-12-02').expect(200);
    expect(res.body).toMatchObject({
      progress: { finished: true, debrief: { diagnosis: 'Inferior STEMI', score: 95 } },
    });
  });

  it('accepts local dates one day either side of the server date only', async () => {
    const agent = guest();
    await agent.get('/api/cases/today?date=2026-12-01').expect(200);
    await agent.get('/api/cases/today?date=2026-12-03').expect(200);
    await agent.get('/api/cases/today?date=2026-12-04').expect(400);
    await agent.get('/api/cases/today?date=2026-11-30').expect(400);
  });

  it('refuses going back to an earlier day after playing a later one', async () => {
    const agent = guest();
    await startPlay(agent, '2026-12-03');
    const res = await agent.get('/api/cases/today?date=2026-12-02').expect(409);
    expect(res.body).toEqual({ error: 'You have already played a later day' });
    await agent.get('/api/cases/today?date=2026-12-03').expect(200);
  });

  it('rejects a malformed or impossible date', async () => {
    await guest().get('/api/cases/today?date=tomorrow').expect(400);
    await guest().get('/api/cases/today?date=2026-13-45').expect(400);
    now = new Date('2026-03-01T12:00:00Z');
    await guest().get('/api/cases/today?date=2026-02-29').expect(400);
    await guest().get('/api/cases/today?date=2026-02-28').expect(200);
  });
});

describe('POST /api/plays/:playId/call', () => {
  it('marks a synonym as correct and returns the debrief and score', async () => {
    const agent = guest();
    const playId = await startPlay(agent);
    const res = await agent
      .post(`/api/plays/${playId}/call`)
      .send({ answer: 'inferior mi', flipped: ['history', 'test'] })
      .expect(200);
    expect(res.body).toMatchObject({
      verdict: 'correct',
      debrief: {
        diagnosis: 'Inferior STEMI',
        score: 80,
        label: 'Solid workup',
        luckyGuess: false,
        decidingChecks: [{ type: 'test', label: 'ECG' }],
        xpGained: 80,
        career: { xp: 80, rank: { id: 'ms3' } },
        rankUp: false,
        locker: {
          stamp: { id: 'emergency', name: 'Emergency', isNew: true },
          unlocked: [{ id: 'first_shift', name: 'First shift' }],
        },
      },
    });
  });

  it('scores a right call before the deciding check as a lucky guess', async () => {
    const agent = guest();
    const playId = await startPlay(agent);
    const res = await agent
      .post(`/api/plays/${playId}/call`)
      .send({ answer: 'stemi', flipped: ['history', 'labs'] })
      .expect(200);
    // Two cards, but not the ECG: (100 - 30) / 4, no clean-call bonus.
    expect(res.body).toMatchObject({
      verdict: 'correct',
      debrief: {
        score: 18,
        label: 'Lucky guess',
        solved: true,
        luckyGuess: true,
        decidingChecks: [{ type: 'test', label: 'ECG' }],
      },
    });
  });

  it('treats a less specific answer as a near miss without ending the case', async () => {
    const agent = guest();
    const playId = await startPlay(agent);
    const res = await agent
      .post(`/api/plays/${playId}/call`)
      .send({ answer: 'ACS', flipped: [] })
      .expect(200);
    expect(res.body).toEqual({ verdict: 'nearMiss' });
  });

  it('ends the case after three wrong calls and refuses more', async () => {
    const agent = guest();
    const playId = await startPlay(agent);
    for (let i = 0; i < 2; i++) {
      await agent
        .post(`/api/plays/${playId}/call`)
        .send({ answer: 'pneumonia', flipped: [] })
        .expect(200, { verdict: 'wrong' });
    }
    const last = await agent
      .post(`/api/plays/${playId}/call`)
      .send({ answer: 'pneumonia', flipped: [] })
      .expect(200);
    expect(last.body).toMatchObject({
      verdict: 'wrong',
      debrief: { score: 0, label: 'Transferred' },
    });
    await agent
      .post(`/api/plays/${playId}/call`)
      .send({ answer: 'stemi', flipped: [] })
      .expect(409);
  });

  it("treats another player's play as unknown", async () => {
    const playId = await startPlay(guest());
    await guest()
      .post(`/api/plays/${playId}/call`)
      .send({ answer: 'stemi', flipped: [] })
      .expect(404);
  });

  it('returns 404 for an unknown play and 400 for a bad body', async () => {
    await guest().post('/api/plays/nope/call').send({ answer: 'x', flipped: [] }).expect(404);
    await guest().post('/api/plays/nope/call').send({ flipped: [] }).expect(400);
  });
});

describe('POST /api/plays/:playId/flip', () => {
  it('keeps flipped cards across a reload and scores them', async () => {
    const agent = guest();
    const playId = await startPlay(agent);
    await agent
      .post(`/api/plays/${playId}/flip`)
      .send({ card: 'labs' })
      .expect(200, { flipped: ['labs'] });
    await agent
      .post(`/api/plays/${playId}/flip`)
      .send({ card: 'labs' })
      .expect(200, { flipped: ['labs'] });
    await agent
      .post(`/api/plays/${playId}/flip`)
      .send({ card: 'test' })
      .expect(200, { flipped: ['labs', 'test'] });

    const reloaded = await agent.get(`/api/cases/today?date=${TODAY}`).expect(200);
    expect(reloaded.body).toMatchObject({
      progress: { flipped: ['labs', 'test'], wrong: 0, finished: false },
    });

    // The reloaded app sends no flips; the server still counts both.
    const res = await agent
      .post(`/api/plays/${playId}/call`)
      .send({ answer: 'stemi', flipped: [] })
      .expect(200);
    expect(res.body).toMatchObject({ debrief: { score: 80 } });

    const done = await agent.get(`/api/cases/today?date=${TODAY}`).expect(200);
    expect(done.body).toMatchObject({
      progress: { flipped: ['labs', 'test'], finished: true, debrief: { score: 80 } },
    });
    await agent.post(`/api/plays/${playId}/flip`).send({ card: 'exam' }).expect(409);
  });

  it("refuses another player's play and a bad card", async () => {
    const playId = await startPlay(guest());
    await guest().post(`/api/plays/${playId}/flip`).send({ card: 'labs' }).expect(404);
    await guest().post(`/api/plays/${playId}/flip`).send({ card: 'xray' }).expect(400);
  });
});

describe('POST /api/plays/:playId/order', () => {
  it('refuses orders on a flip-mode case, a bad body and another player', async () => {
    const agent = guest();
    const playId = await startPlay(agent);
    await agent.post(`/api/plays/${playId}/order`).send({ items: [] }).expect(400);
    await agent
      .post(`/api/plays/${playId}/order`)
      .send({ items: ['labs.cbc'] })
      .expect(409, { error: 'This case has no orders' });
    await guest()
      .post(`/api/plays/${playId}/order`)
      .send({ items: ['labs.cbc'] })
      .expect(404);
  });
});

describe('GET /api/me/stats', () => {
  it('starts empty for a new guest', async () => {
    const res = await guest().get('/api/me/stats?date=2026-12-02').expect(200);
    expect(res.body).toEqual({
      played: 0,
      solved: 0,
      solveRate: 0,
      averageScore: 0,
      labels: {},
      streak: { current: 0, best: 0, callOutAvailable: true },
      career: {
        xp: 0,
        rank: { id: 'ms3', name: 'MS3', xp: 0, office: 'Student workroom' },
        next: { id: 'intern', name: 'Intern', xp: 1000, office: 'Intern workroom' },
      },
      locker: {
        stamps: expect.arrayContaining([
          { id: 'cardiology', name: 'Cardiology', earned: false },
        ]) as unknown,
        achievements: expect.arrayContaining([
          {
            id: 'first_shift',
            name: 'First shift',
            goal: 'Finish your first case',
            target: 1,
            progress: 0,
            earned: false,
          },
        ]) as unknown,
      },
      lastPlayed: null,
    });
  });

  it('counts finished cases and the streak across days', async () => {
    const agent = guest();
    now = new Date('2026-11-30T15:00:00Z');
    await solve(agent, '2026-11-30');
    now = new Date('2026-12-01T15:00:00Z');
    const playId = await startPlay(agent, '2026-12-01');
    for (let i = 0; i < 3; i++) {
      await agent.post(`/api/plays/${playId}/call`).send({ answer: 'flu', flipped: [] });
    }
    now = new Date(`${TODAY}T15:00:00Z`);
    await startPlay(agent); // started today, not finished

    const res = await agent.get('/api/me/stats?date=2026-12-02').expect(200);
    expect(res.body).toEqual({
      played: 2,
      solved: 1,
      solveRate: 50,
      averageScore: 48,
      labels: { 'Sharp call': 1, Transferred: 1 },
      streak: { current: 2, best: 2, callOutAvailable: true },
      career: expect.objectContaining({ xp: 95 }) as unknown,
      locker: expect.anything() as unknown,
      lastPlayed: '2026-12-01',
    });
  });

  it('moves the player up a rank once their scores pass 1,000 XP', async () => {
    const agent = guest();
    let last: { rankUp: boolean; career: { xp: number; rank: { id: string } } } | undefined;
    for (let day = 20; day <= 30; day++) {
      const date = `2026-11-${day}`;
      now = new Date(`${date}T15:00:00Z`);
      const playId = await startPlay(agent, date);
      const res = await agent
        .post(`/api/plays/${playId}/call`)
        .send({ answer: 'stemi', flipped: ['test'] })
        .expect(200);
      last = (res.body as { debrief: typeof last }).debrief;
      if (day < 30) expect(last?.rankUp).toBe(false);
    }
    expect(last).toMatchObject({ rankUp: true, career: { xp: 1045, rank: { id: 'intern' } } });
    // Reopening the case shows the same debrief, rank-up included.
    const again = await agent.get('/api/cases/today?date=2026-11-30').expect(200);
    expect(again.body).toMatchObject({ progress: { debrief: { rankUp: true } } });
  });

  it('rejects a date far from the server date', async () => {
    await guest().get('/api/me/stats?date=2027-01-01').expect(400);
  });
});

describe('the player avatar', () => {
  it('is null until picked, then remembered for that guest only', async () => {
    const agent = guest();
    expect((await agent.get('/api/me/profile').expect(200)).body).toEqual({ avatar: null });
    await agent
      .put('/api/me/avatar')
      .send({ avatar: 'doctor_4' })
      .expect(200, { avatar: 'doctor_4' });
    expect((await agent.get('/api/me/profile').expect(200)).body).toEqual({ avatar: 'doctor_4' });
    await agent.put('/api/me/avatar').send({ avatar: 'doctor_2' }).expect(200);
    expect((await agent.get('/api/me/profile').expect(200)).body).toEqual({ avatar: 'doctor_2' });
    expect((await guest().get('/api/me/profile').expect(200)).body).toEqual({ avatar: null });
  });

  it('makes a guest player for a brand new visitor', async () => {
    const agent = guest();
    const res = await agent.put('/api/me/avatar').send({ avatar: 'doctor_1' }).expect(200);
    expect(res.headers['set-cookie']?.[0]).toContain(`${GUEST_COOKIE}=`);
    await startPlay(agent);
    expect((await agent.get('/api/me/profile').expect(200)).body).toEqual({ avatar: 'doctor_1' });
  });

  it('refuses a doctor that does not exist, without making a player', async () => {
    const bad = await guest().put('/api/me/avatar').send({ avatar: 'doctor_7' }).expect(400);
    expect(bad.headers['set-cookie']).toBeUndefined();
    await guest().put('/api/me/avatar').send({}).expect(400);
  });
});

describe('reset account', () => {
  it('forgets the guest player, so the browser starts over', async () => {
    const agent = guest();
    await agent.put('/api/me/avatar').send({ avatar: 'doctor_3' }).expect(200);
    const firstPlay = await startPlay(agent);

    const res = await agent.post('/api/me/reset').send({}).expect(204);
    const cookie = res.headers['set-cookie']?.[0] ?? '';
    expect(cookie).toMatch(new RegExp(`^${GUEST_COOKIE}=; `));
    expect(cookie).toContain('Max-Age=0');
    expect(cookie).toContain('HttpOnly');

    expect((await agent.get('/api/me/profile').expect(200)).body).toEqual({ avatar: null });
    expect(await startPlay(agent)).not.toBe(firstPlay);
  });

  it('is harmless for a visitor with no player', async () => {
    await guest().post('/api/me/reset').send({}).expect(204);
  });

  it('refuses a form post, so another site cannot reset a player', async () => {
    const agent = guest();
    await startPlay(agent);
    const res = await agent.post('/api/me/reset').type('form').send('x=1').expect(415);
    expect(res.headers['set-cookie']).toBeUndefined();
  });
});
