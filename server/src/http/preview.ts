import { randomUUID } from 'node:crypto';
import express, { type NextFunction, type Request, type Response } from 'express';
import { z } from 'zod';
import { type Case, toCaseView } from '../cases/caseSchema.js';
import type { CaseStore } from '../cases/caseStore.js';
import { MemoryStore } from '../db/memoryStore.js';
import { PlayError, PlayService, type Progress } from '../plays/playService.js';

/**
 * Case preview, for staging only (CASE_PREVIEW=on, docs/deploy.md). It lets
 * the physician reviewer and the team play any case that is in review or
 * served, one after another, without touching the daily case, real plays or
 * stats: preview plays live in memory and vanish on restart (or deploy).
 *
 * - GET  /preview                         an HTML index of the cases, each linking to /?case=<id>
 * - GET  /api/preview/cases/:id           a fresh play of that case (the app's fetchToday)
 * - POST /api/preview/plays/:playId/call  judges a call, exactly like the daily case
 * - POST /api/preview/plays/:playId/order orders workup items in a pick-mode case
 *
 * Production never mounts this router, so unreviewed cases are never served there.
 */

/** Statuses a preview shows. Drafts stay in the repo until an author sends them for review. */
export const previewStatuses = ['in_review', 'approved', 'scheduled', 'live'] as const;

const PREVIEW_PLAYER = 'preview';

const callBody = z.object({
  answer: z.string().trim().min(1).max(200),
  /** Flip mode: card types flipped. Pick mode: catalog item ids ordered. */
  flipped: z.array(z.string().max(40)).max(80),
});

const orderBody = z.object({ items: z.array(z.string().max(40)).min(1).max(20) });

/** True when the environment turns the preview on. */
export function previewEnabled(env: NodeJS.ProcessEnv = process.env): boolean {
  return ['on', 'true', '1'].includes((env.CASE_PREVIEW ?? '').toLowerCase());
}

class PreviewCaseStore implements CaseStore {
  constructor(private readonly cases: Case[]) {}

  get(id: string): Promise<Case | undefined> {
    return Promise.resolve(this.cases.find((caseData) => caseData.id === id));
  }

  forDate(): Promise<Case> {
    return Promise.reject(new Error('Preview cases have no dates'));
  }
}

/** The cases a preview offers: in review first, then served, each by id. */
export function previewCases(all: Case[]): Case[] {
  const order = (caseData: Case) => (caseData.status === 'in_review' ? 0 : 1);
  return all
    .filter((caseData) => (previewStatuses as readonly string[]).includes(caseData.status))
    .sort((a, b) => order(a) - order(b) || a.id.localeCompare(b.id));
}

/** Routes for /api/preview. Mount [previewPage] at /preview for the index. */
export function previewRouter(all: Case[]): express.Router {
  const cases = previewCases(all);
  const caseStore = new PreviewCaseStore(cases);
  const store = new MemoryStore();
  const plays = new PlayService(caseStore, store);
  let player: Promise<string> | undefined;

  const router = express.Router();
  router.use(express.json({ limit: '16kb' }));
  router.use((_req, res, next) => {
    res.setHeader('Cache-Control', 'no-store');
    next();
  });

  router.get('/cases', (_req, res) => {
    res.json(
      cases.map((caseData) => ({
        id: caseData.id,
        status: caseData.status,
        chiefComplaint: caseData.chiefComplaint,
        patient: caseData.patientLook,
      })),
    );
  });

  router.get('/cases/:id', (req, res, next) => {
    void (async () => {
      const caseData = await caseStore.get(req.params.id);
      if (!caseData) {
        res.status(404).json({ error: 'Unknown case' });
        return;
      }
      // One shared preview player; each request is a fresh play.
      player ??= store.createPlayer();
      const playerId = await player;
      const id = randomUUID();
      await store.createPlay({ id, playerId, caseId: caseData.id, date: id });
      res.json({
        // The play's "date" is its id, so a preview always plays the daily rules.
        ...toCaseView(caseData, id, id),
        progress: {
          flipped: [],
          orders: [],
          wrong: 0,
          nearMisses: 0,
          finished: false,
        } satisfies Progress,
        preview: true,
      });
    })().catch(next);
  });

  router.post('/plays/:playId/call', (req, res, next) => {
    void (async () => {
      const body = callBody.safeParse(req.body);
      if (!body.success) {
        res.status(400).json({ error: body.error.issues[0]?.message ?? 'Bad request' });
        return;
      }
      const playerId = player ? await player : PREVIEW_PLAYER;
      res.json(await plays.call(playerId, req.params.playId, body.data.answer, body.data.flipped));
    })().catch(next);
  });

  router.post('/plays/:playId/order', (req, res, next) => {
    void (async () => {
      const body = orderBody.safeParse(req.body);
      if (!body.success) {
        res.status(400).json({ error: body.error.issues[0]?.message ?? 'Bad request' });
        return;
      }
      const playerId = player ? await player : PREVIEW_PLAYER;
      res.json(await plays.order(playerId, req.params.playId, body.data.items));
    })().catch(next);
  });

  router.use((error: unknown, _req: Request, res: Response, next: NextFunction) => {
    if (error instanceof PlayError) {
      res.status(error.status).json({ error: error.message });
      return;
    }
    next(error);
  });

  return router;
}

const escape = (text: string) =>
  text.replace(
    /[&<>"']/g,
    (char) =>
      ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[char] ?? char,
  );

/** Where the web build keeps the patient sprites, relative to its root. */
export const patientImagesDir = 'assets/assets/images/bedside/patients';

/**
 * Maps each patient look to its URL in a web build, given the file names in
 * [patientImagesDir]. `flutter build web --web-content-hash` names them
 * `<look>.<hash>.png`; a plain build keeps `<look>.png`.
 */
export function patientImageUrls(files: string[]): Map<string, string> {
  const urls = new Map<string, string>();
  for (const file of files) {
    const match = /^([a-z_]+)(?:\.[0-9a-f]+)?\.png$/.exec(file);
    if (match?.[1]) urls.set(match[1], `/${patientImagesDir}/${file}`);
  }
  return urls;
}

/**
 * The /preview index: every preview case with its patient, linking into the
 * app. [images] maps a look to its sprite's URL (see [patientImageUrls]).
 */
export function previewPage(
  all: Case[],
  images: Map<string, string> = new Map(),
): express.RequestHandler {
  const rows = previewCases(all)
    .map((caseData) => {
      const src = caseData.patientLook && images.get(caseData.patientLook);
      const picture = src
        ? `<img src="${escape(src)}" alt="" width="66" height="72">`
        : '<span class="blank"></span>';
      return `<li><a href="/?case=${encodeURIComponent(caseData.id)}">${picture}<span><b>${escape(
        caseData.chiefComplaint,
      )}</b><small>${escape(caseData.id)} · ${escape(caseData.specialty)} · ${escape(
        caseData.status.replace('_', ' '),
      )}</small></span></a></li>`;
    })
    .join('\n');
  const html = `<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="robots" content="noindex"><title>Call It case preview</title>
<style>
body{font-family:system-ui,sans-serif;background:#fdf8e3;color:#314d55;margin:0;padding:24px;max-width:760px;margin:auto}
h1{font-size:22px;margin:0 0 4px}p{margin:0 0 16px;font-size:14px}
ul{list-style:none;padding:0;margin:0}li{margin:0 0 8px}
a{display:flex;gap:12px;align-items:center;padding:8px;background:#feefce;border:2px solid #b07d4b;border-radius:4px;color:inherit;text-decoration:none}
a:hover{background:#ebcea7}img,.blank{width:66px;height:72px;image-rendering:pixelated;background:#d6ecec;flex:none}
b{display:block;font-weight:600;font-size:15px}small{display:block;font-size:12px;opacity:.75;margin-top:2px}
</style></head><body>
<h1>Case preview</h1>
<p>Staging only. Pick a patient to play that case now. Cases in review are not yet signed off by a physician; preview plays are not saved and don't count toward stats or streaks.</p>
<ul>
${rows}
</ul></body></html>`;
  return (_req, res) => {
    res.setHeader('Cache-Control', 'no-store');
    res.type('html').send(html);
  };
}
