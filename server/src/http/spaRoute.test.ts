import { describe, expect, it } from 'vitest';
import { spaRoute } from './spaRoute.js';

describe('spaRoute', () => {
  it.each(['/', '/case', '/stats/today'])('serves the shell for page %s', (p) => {
    expect(spaRoute.test(p)).toBe(true);
  });

  it.each([
    '/assets/assets/audio/tap.mp3',
    '/assets/AssetManifest.bin.json',
    '/api/today',
    '/main.dart.js',
    '/favicon.png',
  ])('leaves %s to 404 when the file is missing', (p) => {
    expect(spaRoute.test(p)).toBe(false);
  });
});
