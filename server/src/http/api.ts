import express, {
  type NextFunction,
  type Request,
  type RequestHandler,
  type Response,
} from 'express';
import { z } from 'zod';
import { cardTypes, toCaseView } from '../cases/caseSchema.js';
import { PlayError, type PlayService } from '../plays/playService.js';

const callBody = z.object({
  answer: z.string().trim().min(1).max(200),
  flipped: z.array(z.enum(cardTypes)).max(cardTypes.length),
});

const dateQuery = z.object({
  date: z
    .string()
    .regex(/^\d{4}-\d{2}-\d{2}$/)
    .optional(),
});

/** Express 4 does not catch rejected promises; this forwards them to `next`. */
function handle(fn: (req: Request, res: Response) => Promise<void>): RequestHandler {
  return (req, res, next) => {
    fn(req, res).catch(next);
  };
}

/** The JSON API under /api. Kept separate from the server so tests can mount it alone. */
export function apiRouter(plays: PlayService): express.Router {
  const router = express.Router();
  router.use(express.json({ limit: '16kb' }));

  // Today's case for this player, without answers. `date` is the player's
  // local date so the case switches at their midnight.
  router.get(
    '/cases/today',
    handle(async (req, res) => {
      const query = dateQuery.safeParse(req.query);
      if (!query.success) {
        res.status(400).json({ error: 'date must be YYYY-MM-DD' });
        return;
      }
      const date = query.data.date ?? new Date().toISOString().slice(0, 10);
      const { caseData, play } = await plays.start(date);
      res.json(toCaseView(caseData, play.id));
    }),
  );

  router.post(
    '/plays/:playId/call',
    handle(async (req, res) => {
      const body = callBody.safeParse(req.body);
      if (!body.success) {
        res.status(400).json({ error: body.error.issues[0]?.message ?? 'Bad request' });
        return;
      }
      const playId = req.params.playId ?? '';
      const outcome = await plays.call(playId, body.data.answer, body.data.flipped);
      res.json(outcome);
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
