import * as Sentry from '@sentry/node';

/** Settings for Sentry, read from the environment. No DSN means Sentry is off. */
export interface SentrySettings {
  dsn: string | undefined;
  environment: string;
  release: string | undefined;
  tracesSampleRate: number;
}

export function sentrySettings(env: NodeJS.ProcessEnv = process.env): SentrySettings {
  const rate = Number.parseFloat(env.SENTRY_TRACES_SAMPLE_RATE ?? '');
  return {
    dsn: env.SENTRY_DSN || undefined,
    // Railway sets RAILWAY_ENVIRONMENT_NAME (staging / production) and the commit sha.
    environment: env.SENTRY_ENVIRONMENT ?? env.RAILWAY_ENVIRONMENT_NAME ?? 'development',
    release: env.SENTRY_RELEASE ?? env.RAILWAY_GIT_COMMIT_SHA,
    tracesSampleRate: Number.isFinite(rate) && rate >= 0 && rate <= 1 ? rate : 1,
  };
}

/** Starts Sentry (errors, tracing, logs). Returns false when no DSN is set. */
export function initSentry(settings: SentrySettings = sentrySettings()): boolean {
  if (!settings.dsn) return false;
  Sentry.init({
    dsn: settings.dsn,
    environment: settings.environment,
    release: settings.release,
    tracesSampleRate: settings.tracesSampleRate,
    enableLogs: true,
    integrations: [Sentry.consoleLoggingIntegration({ levels: ['log', 'warn', 'error'] })],
    // No request bodies, cookies, user fields or local variables: answers and player ids
    // stay out of Sentry.
    dataCollection: {
      userInfo: false,
      cookies: false,
      httpBodies: [],
      stackFrameVariables: false,
    },
  });
  return true;
}
