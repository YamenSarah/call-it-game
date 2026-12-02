import express from 'express';
import type { DiagnosisList } from '../diagnoses/diagnosisList.js';

/**
 * GET /diagnoses: the autocomplete vocabulary. It takes no case, play or
 * date, so the response can't carry anything about today's answer, and
 * browsers may cache it.
 */
export function diagnosesRouter(list: DiagnosisList): express.Router {
  const router = express.Router();
  const body = JSON.stringify(list);
  router.get('/diagnoses', (_req, res) => {
    res.setHeader('Cache-Control', 'public, max-age=3600');
    res.type('json').send(body);
  });
  return router;
}
