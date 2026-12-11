import express from 'express';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import request from 'supertest';
import { beforeAll, describe, expect, it } from 'vitest';
import type { Case } from '../cases/caseSchema.js';
import { readCaseFiles } from '../cases/caseStore.js';
import {
  patientImageUrls,
  previewCases,
  previewEnabled,
  previewPage,
  previewRouter,
} from './preview.js';

const casesDir = path.resolve(
  path.dirname(fileURLToPath(import.meta.url)),
  '../../../shared/cases',
);

let all: Case[];
let app: express.Express;

beforeAll(async () => {
  all = (await readCaseFiles(casesDir)).map(({ caseData }) => caseData);
  app = express();
  app.use('/api/preview', previewRouter(all));
  app.get('/preview', previewPage(all, patientImageUrls(['woman_hijab.0fc720eb.png'])));
});

describe('case preview', () => {
  it('plays a pick-mode case: orders, results, then a scored call', async () => {
    const agent = request.agent(app);
    const view = await agent.get('/api/preview/cases/appendicitis-migrating-pain').expect(200);
    const body = view.body as { playId: string; mode: string; budget: number; cards: object[] };
    expect(body).toMatchObject({ mode: 'pick', budget: 60 });
    expect(JSON.stringify(body)).not.toContain('McBurney');
    const order = await agent
      .post(`/api/preview/plays/${body.playId}/order`)
      .send({ items: ['exam.abdomen', 'imaging.ct_abdomen'] })
      .expect(200);
    expect(order.body).toMatchObject({ minutes: 14 });
    expect(JSON.stringify(order.body)).toContain('McBurney');
    const call = await agent
      .post(`/api/preview/plays/${body.playId}/call`)
      .send({ answer: 'appendicitis', flipped: [] })
      .expect(200);
    expect(call.body).toMatchObject({ debrief: { score: 96, minutes: 14, luckyGuess: false } });
  });

  it('finds patient sprites in a hashed or plain web build', () => {
    const urls = patientImageUrls(['man_beard.1a2b3c4d.png', 'older_man.png', 'notes.txt']);
    expect(urls.get('man_beard')).toBe(
      '/assets/assets/images/bedside/patients/man_beard.1a2b3c4d.png',
    );
    expect(urls.get('older_man')).toBe('/assets/assets/images/bedside/patients/older_man.png');
    expect(urls.size).toBe(2);
  });

  it('is off unless CASE_PREVIEW turns it on', () => {
    expect(previewEnabled({})).toBe(false);
    expect(previewEnabled({ CASE_PREVIEW: 'on' })).toBe(true);
    expect(previewEnabled({ CASE_PREVIEW: 'off' })).toBe(false);
  });

  it('offers cases in review and served cases, never drafts', () => {
    const [sample] = all;
    if (!sample) throw new Error('no cases');
    const offered = previewCases([
      ...all,
      { ...sample, id: 'a-draft', status: 'draft' },
      { ...sample, id: 'a-retired', status: 'retired' },
    ]);
    const ids = offered.map((caseData) => caseData.id);
    expect(ids).toContain('demo-chest-pain');
    expect(ids).toContain('gout-after-wedding-buffet');
    expect(ids).not.toContain('a-draft');
    expect(ids).not.toContain('a-retired');
    expect(offered[0]?.status).toBe('in_review');
  });

  it('lists cases without answers', async () => {
    const res = await request(app).get('/api/preview/cases').expect(200);
    const body = res.body as Record<string, unknown>[];
    expect(body.length).toBe(previewCases(all).length);
    expect(JSON.stringify(body)).not.toContain('accepted');
  });

  it('starts a fresh play of any case and judges calls on it', async () => {
    const first = await request(app)
      .get('/api/preview/cases/gout-after-wedding-buffet')
      .expect(200);
    const second = await request(app)
      .get('/api/preview/cases/gout-after-wedding-buffet')
      .expect(200);
    const view = first.body as { playId: string; patient: string; preview: boolean };
    expect(view.patient).toBe('man_beard');
    expect(view.preview).toBe(true);
    expect(JSON.stringify(first.body)).not.toContain('accepted');
    expect((second.body as { playId: string }).playId).not.toBe(view.playId);

    const wrong = await request(app)
      .post(`/api/preview/plays/${view.playId}/call`)
      .send({ answer: 'cellulitis', flipped: ['history'] })
      .expect(200);
    expect((wrong.body as { verdict: string }).verdict).toBe('wrong');
    const right = await request(app)
      .post(`/api/preview/plays/${view.playId}/call`)
      .send({ answer: 'gout', flipped: ['history', 'test'] })
      .expect(200);
    expect(right.body).toMatchObject({ verdict: 'correct', debrief: { diagnosis: 'Gout' } });
  });

  it('answers 404 for an unknown case or play', async () => {
    await request(app).get('/api/preview/cases/nope').expect(404);
    await request(app)
      .post('/api/preview/plays/00000000-0000-0000-0000-000000000000/call')
      .send({ answer: 'gout', flipped: [] })
      .expect(404);
  });

  it('serves an index page linking each case into the app', async () => {
    const res = await request(app).get('/preview').expect(200);
    expect(res.text).toContain('href="/?case=gout-after-wedding-buffet"');
    expect(res.text).toContain(
      'src="/assets/assets/images/bedside/patients/woman_hijab.0fc720eb.png"',
    );
  });
});
