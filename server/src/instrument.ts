// Loaded before the app with `node --import ./dist/instrument.js`, so Sentry can
// patch Express and http before they are imported. See docs/deploy.md.
import { initSentry } from './observability/sentry.js';

initSentry();
