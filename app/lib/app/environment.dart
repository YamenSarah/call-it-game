/// Which deployment this build is for: `staging`, `production`, or empty for
/// a local build. The Dockerfile passes Railway's environment name as
/// `--dart-define=APP_ENVIRONMENT=...`.
const String appEnvironment = String.fromEnvironment('APP_ENVIRONMENT');

/// Staging builds show the debug tools in Settings. Production never does.
/// Locally, build with `--dart-define=APP_ENVIRONMENT=staging` to see them.
const bool kDebugTools = appEnvironment == 'staging';
