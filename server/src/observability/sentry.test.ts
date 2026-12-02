import { describe, expect, it } from 'vitest';
import { initSentry, sentrySettings } from './sentry.js';

describe('sentrySettings', () => {
  it('is off with no DSN and defaults to development', () => {
    const s = sentrySettings({});
    expect(s.dsn).toBeUndefined();
    expect(s.environment).toBe('development');
    expect(s.tracesSampleRate).toBe(1);
    expect(initSentry(s)).toBe(false);
  });

  it('uses Railway environment and commit when present', () => {
    const s = sentrySettings({
      SENTRY_DSN: 'https://key@o1.ingest.sentry.io/1',
      RAILWAY_ENVIRONMENT_NAME: 'staging',
      RAILWAY_GIT_COMMIT_SHA: 'abc123',
      SENTRY_TRACES_SAMPLE_RATE: '0.2',
    });
    expect(s.environment).toBe('staging');
    expect(s.release).toBe('abc123');
    expect(s.tracesSampleRate).toBe(0.2);
  });

  it('ignores an invalid sample rate', () => {
    expect(sentrySettings({ SENTRY_TRACES_SAMPLE_RATE: '5' }).tracesSampleRate).toBe(1);
  });
});
