import type { ConfigOptions } from '@colyseus/tools';
import * as Sentry from '@sentry/node';
import express from 'express';
import { existsSync, readdirSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { FileCaseStore, readCaseFiles } from './cases/caseStore.js';
import { createStore } from './db/index.js';
import { apiRouter } from './http/api.js';
import { diagnoses } from './diagnoses/diagnosisList.js';
import { diagnosesRouter } from './http/diagnoses.js';
import { leaguesRouter } from './http/leagues.js';
import { LeagueService } from './leagues/leagueService.js';
import {
  patientImagesDir,
  patientImageUrls,
  previewEnabled,
  previewPage,
  previewRouter,
} from './http/preview.js';
import { PlayService } from './plays/playService.js';
import { spaRoute } from './http/spaRoute.js';

const here = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(here, '../..');

/** Case JSON files. Override with CASES_DIR. */
const casesDir = process.env.CASES_DIR ?? path.join(repoRoot, 'shared/cases');
/** The Flutter web build, served as static files. Override with WEB_DIR. */
const webDir = process.env.WEB_DIR ?? path.join(repoRoot, 'app/build/web');

/** Files the browser must re-check on every load. */
const revalidate = new Set([
  'index.html',
  'flutter_bootstrap.js',
  'flutter_service_worker.js',
  'manifest.json',
  'precache_manifest.json',
  'version.json',
]);

/** Postgres when DATABASE_URL is set, else memory (see docs/deploy.md). */
const store = await createStore();
const plays = new PlayService(await FileCaseStore.load(casesDir), store);
const leagues = new LeagueService(store);
/** Staging's case preview (CASE_PREVIEW=on): every case in review, playable on demand. */
const previewCaseList = previewEnabled()
  ? (await readCaseFiles(casesDir)).map(({ caseData }) => caseData)
  : undefined;

/**
 * One process serves the JSON API, the Colyseus websocket (case races later)
 * and the Flutter web build, like Wordle VS. Rooms are registered in
 * initializeGameServer when the first real-time feature lands.
 */
// @colyseus/tools ships CommonJS types, so its default `config()` helper is not
// callable under NodeNext. It only returns its argument, so a typed object is equivalent.
const app: ConfigOptions = {
  initializeGameServer: (gameServer) => {
    // No rooms yet. Live case races (v1.1) define the first one here.
    gameServer.onShutdown(() => store.close());
  },

  initializeExpress: (app) => {
    // The autocomplete vocabulary: one list for everyone, never per case.
    app.use('/api', diagnosesRouter(diagnoses));
    app.get('/health', (_req, res) => {
      res.json({ ok: true });
    });
    app.use('/api/leagues', leaguesRouter(leagues, store));
    if (previewCaseList) {
      app.use('/api/preview', previewRouter(previewCaseList));
      const sprites = path.join(webDir, patientImagesDir);
      const images = patientImageUrls(existsSync(sprites) ? readdirSync(sprites) : []);
      app.get('/preview', previewPage(previewCaseList, images));
    }
    app.use('/api', apiRouter(plays, store));

    if (existsSync(webDir)) {
      app.use(
        express.static(webDir, {
          index: 'index.html',
          maxAge: '1h',
          setHeaders: (res, filePath) => {
            // Entry files must revalidate so a deploy is picked up; the rest
            // are content-hashed by `flutter build web --web-content-hash`.
            if (revalidate.has(path.basename(filePath))) {
              res.setHeader('Cache-Control', 'no-cache');
            }
          },
        }),
      );
      // Single-page app: unknown pages fall back to the Flutter shell. A
      // missing file (a path with an extension, or anything under /assets/)
      // is a 404, never the shell: an audio player handed HTML fails silently.
      app.get(spaRoute, (_req, res) => {
        res.setHeader('Cache-Control', 'no-cache');
        res.sendFile(path.join(webDir, 'index.html'));
      });
    }

    // Reports unhandled route errors to Sentry; does nothing when Sentry is off.
    Sentry.setupExpressErrorHandler(app);
  },
};

export default app;
