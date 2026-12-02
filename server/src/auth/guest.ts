import type { Request, RequestHandler } from 'express';
import type { Store } from '../db/store.js';

/** The cookie holding a guest player's id. Accounts later link to this id. */
export const GUEST_COOKIE = 'callit_player';

/** About 400 days, the longest lifetime browsers accept. Refreshed on every visit. */
const MAX_AGE_SECONDS = 400 * 24 * 60 * 60;

declare module 'express-serve-static-core' {
  interface Request {
    /** Set by `guestPlayer()`: the player making this request. */
    playerId?: string;
  }
}

export function readCookie(header: string | undefined, name: string): string | undefined {
  if (!header) return undefined;
  for (const part of header.split(';')) {
    const index = part.indexOf('=');
    if (index < 0) continue;
    if (part.slice(0, index).trim() !== name) continue;
    try {
      return decodeURIComponent(part.slice(index + 1).trim());
    } catch {
      return undefined;
    }
  }
  return undefined;
}

function isHttps(req: Request): boolean {
  return req.secure || req.get('x-forwarded-proto')?.split(',')[0]?.trim() === 'https';
}

/**
 * Gives every visitor a player: the one named by their cookie, or a new guest.
 * The cookie is HttpOnly so page scripts never see it, and is re-sent each
 * time to keep it from expiring while the player keeps coming back.
 */
export function guestPlayer(store: Store): RequestHandler {
  return (req, res, next) => {
    const fromCookie = readCookie(req.headers.cookie, GUEST_COOKIE);
    const resolve = async (): Promise<string> => {
      if (fromCookie && (await store.playerExists(fromCookie))) return fromCookie;
      return store.createPlayer();
    };
    resolve()
      .then((playerId) => {
        req.playerId = playerId;
        const attributes = [
          `${GUEST_COOKIE}=${encodeURIComponent(playerId)}`,
          'Path=/',
          `Max-Age=${MAX_AGE_SECONDS}`,
          'HttpOnly',
          'SameSite=Lax',
        ];
        if (isHttps(req)) attributes.push('Secure');
        res.append('Set-Cookie', attributes.join('; '));
        next();
      })
      .catch(next);
  };
}

/** The player `guestPlayer()` attached. Throws if the middleware did not run. */
export function playerOf(req: Request): string {
  if (!req.playerId) throw new Error('guestPlayer middleware is missing');
  return req.playerId;
}
