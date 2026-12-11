import type { Request, RequestHandler, Response } from 'express';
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

function setCookie(req: Request, res: Response, playerId: string): void {
  const attributes = [
    `${GUEST_COOKIE}=${encodeURIComponent(playerId)}`,
    'Path=/',
    `Max-Age=${MAX_AGE_SECONDS}`,
    'HttpOnly',
    'SameSite=Lax',
  ];
  if (isHttps(req)) attributes.push('Secure');
  res.append('Set-Cookie', attributes.join('; '));
}

/**
 * Tells the browser to forget its guest player: the next request that starts
 * a play makes a new one. The old player's plays stay in the database but no
 * longer belong to this browser.
 */
export function clearGuestCookie(req: Request, res: Response): void {
  const attributes = [`${GUEST_COOKIE}=`, 'Path=/', 'Max-Age=0', 'HttpOnly', 'SameSite=Lax'];
  if (isHttps(req)) attributes.push('Secure');
  res.append('Set-Cookie', attributes.join('; '));
}

/**
 * Finds the player named by the visitor's cookie. With `create`, a visitor
 * without a known player gets a new guest; leave it off for routes that only
 * read, so bots and stray requests do not fill the players table. The cookie
 * is HttpOnly so page scripts never see it, and is re-sent each time to keep
 * it from expiring while the player keeps coming back.
 */
export function guestPlayer(store: Store, { create }: { create: boolean }): RequestHandler {
  return (req, res, next) => {
    const fromCookie = readCookie(req.headers.cookie, GUEST_COOKIE);
    const resolve = async (): Promise<string | undefined> => {
      if (fromCookie && (await store.playerExists(fromCookie))) return fromCookie;
      return create ? store.createPlayer() : undefined;
    };
    resolve()
      .then((playerId) => {
        if (playerId) {
          req.playerId = playerId;
          setCookie(req, res, playerId);
        }
        next();
      })
      .catch(next);
  };
}

/** The player `guestPlayer({ create: true })` attached. Throws if it did not run. */
export function playerOf(req: Request): string {
  if (!req.playerId) throw new Error('guestPlayer middleware is missing');
  return req.playerId;
}
