import express, { type NextFunction, type Request, type Response } from 'express';
import { z } from 'zod';
import { clearGuestCookie, guestPlayer, playerOf } from '../auth/guest.js';
import { cardTypes, toCaseView } from '../cases/caseSchema.js';
import type { Store } from '../db/store.js';
import { PlayError, type PlayService } from '../plays/playService.js';
import { handle } from './handle.js';

const callBody = z.object({
  answer: z.string().trim().min(1).max(200),
  /** Flip mode: card types flipped. Pick mode: catalog item ids ordered. */
  flipped: z.array(z.string().max(40)).max(80),
});

const orderBody = z.object({ items: z.array(z.string().max(40)).min(1).max(20) });

const flipBody = z.object({ card: z.enum(cardTypes) });

/**
 * The six doctors a player can pick to stand in for them in the office. The
 * client draws them (`Doctor` in app/lib/avatar); the server only keeps which.
 */
export const avatars = [
  'doctor_1',
  'doctor_2',
  'doctor_3',
  'doctor_4',
  'doctor_5',
  'doctor_6',
] as const;

const avatarBody = z.object({ avatar: z.enum(avatars) });

const dateQuery = z.object({
  date: z
    .string()
    .regex(/^\d{4}-\d{2}-\d{2}$/)
    .optional(),
});

/** The JSON API under /api. Kept separate from the server so tests can mount it alone. */
export function apiRouter(plays: PlayService, store: Store): express.Router {
  const router = express.Router();
  router.use(express.json({ limit: '16kb' }));
  // Players are guests until accounts arrive. Only starting a play creates one.
  const newOrKnownPlayer = guestPlayer(store, { create: true });
  const knownPlayer = guestPlayer(store, { create: false });

  // Today's case for this player, without answers. `date` is the player's
  // local date so the case switches at their midnight. One play per player
  // per date: asking again returns the same play and where it stands.
  router.get(
    '/cases/today',
    newOrKnownPlayer,
    handle(async (req, res) => {
      const query = dateQuery.safeParse(req.query);
      if (!query.success) {
        res.status(400).json({ error: 'date must be YYYY-MM-DD' });
        return;
      }
      const date = query.data.date ?? plays.today();
      const { caseData, play, progress } = await plays.start(playerOf(req), date);
      res.setHeader('Cache-Control', 'no-store');
      res.json({ ...toCaseView(caseData, play.id, play.date), progress });
    }),
  );

  // Lifetime stats and the shift streak. `date` is the player's local date.
  router.get(
    '/me/stats',
    knownPlayer,
    handle(async (req, res) => {
      const query = dateQuery.safeParse(req.query);
      if (!query.success) {
        res.status(400).json({ error: 'date must be YYYY-MM-DD' });
        return;
      }
      // A visitor with no player yet simply has empty stats.
      const stats = await plays.stats(req.playerId, query.data.date ?? plays.today());
      res.setHeader('Cache-Control', 'no-store');
      res.json(stats);
    }),
  );

  // The player's profile: for now only the doctor they picked, null until
  // they pick one (the game then asks on the way into the office).
  router.get(
    '/me/profile',
    knownPlayer,
    handle(async (req, res) => {
      const avatar = req.playerId ? await store.getAvatar(req.playerId) : undefined;
      res.setHeader('Cache-Control', 'no-store');
      res.json({ avatar: avatar ?? null });
    }),
  );

  // Picking a doctor can be the very first thing a new visitor does, so it
  // makes a guest player, but only for a valid pick.
  router.put(
    '/me/avatar',
    (req, res, next) => {
      const body = avatarBody.safeParse(req.body);
      if (!body.success) {
        res.status(400).json({ error: 'Unknown avatar' });
        return;
      }
      res.locals.avatar = body.data.avatar;
      next();
    },
    newOrKnownPlayer,
    handle(async (req, res) => {
      const avatar = res.locals.avatar as (typeof avatars)[number];
      await store.setAvatar(playerOf(req), avatar);
      res.json({ avatar });
    }),
  );

  // Reset account: the browser forgets its guest player, so the next visit
  // starts over as a new player. The client clears its own storage too.
  // Leagues and plays stay with the old player; deleting it would close any
  // league it owns for everyone else in it.
  // JSON only: a plain form on another site can't send it, so no other site
  // can reset a player.
  router.post('/me/reset', (req, res) => {
    if (!req.is('application/json')) {
      res.status(415).json({ error: 'Send JSON' });
      return;
    }
    clearGuestCookie(req, res);
    res.setHeader('Cache-Control', 'no-store');
    res.status(204).end();
  });

  router.post(
    '/plays/:playId/call',
    knownPlayer,
    handle(async (req, res) => {
      const body = callBody.safeParse(req.body);
      if (!body.success) {
        res.status(400).json({ error: body.error.issues[0]?.message ?? 'Bad request' });
        return;
      }
      const playId = req.params.playId ?? '';
      const outcome = await plays.call(req.playerId, playId, body.data.answer, body.data.flipped);
      res.json(outcome);
    }),
  );

  // Records a flipped card as it happens, so a reload can't take it back.
  router.post(
    '/plays/:playId/flip',
    knownPlayer,
    handle(async (req, res) => {
      const body = flipBody.safeParse(req.body);
      if (!body.success) {
        res.status(400).json({ error: body.error.issues[0]?.message ?? 'Bad request' });
        return;
      }
      res.json(await plays.flip(req.playerId, req.params.playId ?? '', body.data.card));
    }),
  );

  // Orders workup items in a pick-mode case; returns every order so far with its result.
  router.post(
    '/plays/:playId/order',
    knownPlayer,
    handle(async (req, res) => {
      const body = orderBody.safeParse(req.body);
      if (!body.success) {
        res.status(400).json({ error: body.error.issues[0]?.message ?? 'Bad request' });
        return;
      }
      res.json(await plays.order(req.playerId, req.params.playId ?? '', body.data.items));
    }),
  );

  router.use((error: unknown, _req: Request, res: Response, next: NextFunction) => {
    if (error instanceof PlayError) {
      res.status(error.status).json({ error: error.message });
      return;
    }
    next(error);
  });

  return router;
}
