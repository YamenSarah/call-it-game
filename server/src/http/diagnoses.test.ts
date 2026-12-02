import express from 'express';
import request from 'supertest';
import { describe, expect, it } from 'vitest';
import { diagnoses } from '../diagnoses/diagnosisList.js';
import { diagnosesRouter } from './diagnoses.js';

const app = express();
app.use('/api', diagnosesRouter(diagnoses));

describe('GET /api/diagnoses', () => {
  it('returns the whole vocabulary, cacheable', async () => {
    const res = await request(app).get('/api/diagnoses').expect(200);
    expect(res.headers['content-type']).toMatch(/json/);
    expect(res.headers['cache-control']).toBe('public, max-age=3600');
    const body = res.body as { version: number; diagnoses: { name: string }[] };
    expect(body.version).toBe(diagnoses.version);
    expect(body.diagnoses).toHaveLength(diagnoses.entries.length);
    expect(body.diagnoses.map((entry) => entry.name)).toContain('Inferior STEMI');
  });

  it('is the same list whatever the date, so it cannot hint at a case', async () => {
    const today = await request(app).get('/api/diagnoses?date=2026-12-02');
    const other = await request(app).get('/api/diagnoses?date=2027-01-15');
    expect(today.text).toBe(other.text);
    expect(today.text).not.toMatch(/accepted|nearMiss|pearl|keyClue|caseId|playId/);
  });
});
