import express, { type NextFunction, type Request, type Response } from 'express';
import { z } from 'zod';
import { guestPlayer, playerOf } from '../auth/guest.js';
import type { Store } from '../db/store.js';
import { LeagueError, periods, type LeagueService } from '../leagues/leagueService.js';
import { handle } from './handle.js';

const createBody = z.object({
  name: z.string().max(200),
  displayName: z.string().max(200),
});

const joinBody = z.object({
  code: z.string().max(40),
  displayName: z.string().max(200),
});

const boardQuery = z.object({
  period: z.enum(periods).default('day'),
  date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
});

/**
 * League endpoints under /api/leagues. Creating or joining makes a guest
 * player if the visitor has none, so an invite link works on a first visit.
 */
export function leaguesRouter(leagues: LeagueService, store: Store): express.Router {
  const router = express.Router();
  router.use(express.json({ limit: '4kb' }));
  const newOrKnownPlayer = guestPlayer(store, { create: true });
  const knownPlayer = guestPlayer(store, { create: false });

  router.get(
    '/leagues',
    knownPlayer,
    handle(async (req, res) => {
      res.setHeader('Cache-Control', 'no-store');
      res.json({ leagues: await leagues.mine(req.playerId) });
    }),
  );

  router.post(
    '/leagues',
    newOrKnownPlayer,
    handle(async (req, res) => {
      const body = createBody.safeParse(req.body);
      if (!body.success) {
        res.status(400).json({ error: 'name and displayName are required' });
        return;
      }
      const league = await leagues.create(playerOf(req), body.data.name, body.data.displayName);
      res.status(201).json(league);
    }),
  );

  // Joining comes before /:code so "join" is never read as a code.
  router.post(
    '/leagues/join',
    newOrKnownPlayer,
    handle(async (req, res) => {
      const body = joinBody.safeParse(req.body);
      if (!body.success) {
        res.status(400).json({ error: 'code and displayName are required' });
        return;
      }
      res.json(await leagues.join(playerOf(req), body.data.code, body.data.displayName));
    }),
  );

  // What an invite link shows before joining: the name and head count only.
  router.get(
    '/leagues/:code',
    handle(async (req, res) => {
      res.setHeader('Cache-Control', 'no-store');
      res.json(await leagues.preview(req.params.code ?? ''));
    }),
  );

  router.get(
    '/leagues/:code/board',
    knownPlayer,
    handle(async (req, res) => {
      const query = boardQuery.safeParse(req.query);
      if (!query.success) {
        res.status(400).json({ error: 'period must be day, week or all; date YYYY-MM-DD' });
        return;
      }
      res.setHeader('Cache-Control', 'no-store');
      res.json(
        await leagues.board(
          req.playerId,
          req.params.code ?? '',
          query.data.period,
          query.data.date,
        ),
      );
    }),
  );

  router.delete(
    '/leagues/:code/membership',
    knownPlayer,
    handle(async (req, res) => {
      if (!req.playerId) {
        res.status(404).json({ error: 'You are not in this league' });
        return;
      }
      await leagues.leave(req.playerId, req.params.code ?? '');
      res.status(204).end();
    }),
  );

  router.use((error: unknown, _req: Request, res: Response, next: NextFunction) => {
    if (error instanceof LeagueError) {
      res.status(error.status).json({ error: error.message });
      return;
    }
    next(error);
  });

  return router;
}
