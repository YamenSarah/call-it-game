import express from 'express';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import request from 'supertest';
import { beforeAll, describe, expect, it } from 'vitest';
import { FileCaseStore } from '../cases/caseStore.js';
import { PlayService } from '../plays/playService.js';
import { apiRouter } from './api.js';

const casesDir = path.resolve(
  path.dirname(fileURLToPath(import.meta.url)),
  '../../../shared/cases',
);

let app: express.Express;

beforeAll(async () => {
  app = express();
  app.use('/api', apiRouter(new PlayService(await FileCaseStore.load(casesDir))));
});

async function startPlay(): Promise<string> {
  const res = await request(app).get('/api/cases/today?date=2026-12-02').expect(200);
  return (res.body as { playId: string }).playId;
}

describe('GET /api/cases/today', () => {
  it('returns the case without answers, diagnosis, pearl or key clues', async () => {
    const res = await request(app).get('/api/cases/today?date=2026-12-02').expect(200);
    const body = JSON.stringify(res.body);
    expect(res.body).toMatchObject({
      id: 'demo-chest-pain',
      tokens: 5,
      patient: 'older_man',
      symptoms: ['heart'],
    });
    expect(body).not.toMatch(/accepted|nearMiss|diagnosis|pearl|keyClue|STEMI/);
  });

  it('rejects a malformed date', async () => {
    await request(app).get('/api/cases/today?date=tomorrow').expect(400);
  });
});

describe('POST /api/plays/:playId/call', () => {
  it('marks a synonym as correct and returns the debrief and score', async () => {
    const playId = await startPlay();
    const res = await request(app)
      .post(`/api/plays/${playId}/call`)
      .send({ answer: 'inferior mi', flipped: ['history', 'test'] })
      .expect(200);
    expect(res.body).toMatchObject({
      verdict: 'correct',
      debrief: { diagnosis: 'Inferior STEMI', score: 80, label: 'Solid workup' },
    });
  });

  it('treats a less specific answer as a near miss without ending the case', async () => {
    const playId = await startPlay();
    const res = await request(app)
      .post(`/api/plays/${playId}/call`)
      .send({ answer: 'ACS', flipped: [] })
      .expect(200);
    expect(res.body).toEqual({ verdict: 'nearMiss' });
  });

  it('ends the case after three wrong calls and refuses more', async () => {
    const playId = await startPlay();
    for (let i = 0; i < 2; i++) {
      await request(app)
        .post(`/api/plays/${playId}/call`)
        .send({ answer: 'pneumonia', flipped: [] })
        .expect(200, { verdict: 'wrong' });
    }
    const last = await request(app)
      .post(`/api/plays/${playId}/call`)
      .send({ answer: 'pneumonia', flipped: [] })
      .expect(200);
    expect(last.body).toMatchObject({ verdict: 'wrong', debrief: { score: 0 } });
    await request(app)
      .post(`/api/plays/${playId}/call`)
      .send({ answer: 'stemi', flipped: [] })
      .expect(409);
  });

  it('returns 404 for an unknown play and 400 for a bad body', async () => {
    await request(app).post('/api/plays/nope/call').send({ answer: 'x', flipped: [] }).expect(404);
    await request(app).post('/api/plays/nope/call').send({ flipped: [] }).expect(400);
  });
});
