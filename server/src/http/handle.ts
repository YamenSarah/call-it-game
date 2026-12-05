import type { Request, RequestHandler, Response } from 'express';

/** Express 4 does not catch rejected promises; this forwards them to `next`. */
export function handle(fn: (req: Request, res: Response) => Promise<void>): RequestHandler {
  return (req, res, next) => {
    fn(req, res).catch(next);
  };
}
