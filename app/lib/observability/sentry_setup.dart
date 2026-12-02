import 'package:material_ui/material_ui.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// Sentry settings, compiled in with `--dart-define` (see the `Dockerfile` and
/// `docs/deploy.md`). An empty DSN turns Sentry off, as in tests and local dev.
class SentrySettings {
  const new({
    required this.dsn,
    required this.environment,
    required this.release,
    required this.tracesSampleRate,
  });

  /// Reads the `--dart-define` values baked into this build.
  factory fromEnvironment() => SentrySettings.parse(
    dsn: const String.fromEnvironment('SENTRY_DSN'),
    environment: const String.fromEnvironment('SENTRY_ENVIRONMENT'),
    release: const String.fromEnvironment('SENTRY_RELEASE'),
    tracesSampleRate: const String.fromEnvironment('SENTRY_TRACES_SAMPLE_RATE'),
  );

  /// Builds settings from raw strings, falling back to safe defaults.
  factory parse({
    required String dsn,
    required String environment,
    required String release,
    required String tracesSampleRate,
  }) {
    final rate = double.tryParse(tracesSampleRate);
    return SentrySettings(
      dsn: dsn,
      environment: environment.isEmpty ? 'development' : environment,
      release: release.isEmpty ? null : release,
      tracesSampleRate: rate != null && rate >= 0 && rate <= 1 ? rate : 1,
    );
  }

  final String dsn;
  final String environment;
  final String? release;
  final double tracesSampleRate;

  bool get enabled => dsn.isNotEmpty;

  /// Applies these settings: errors, tracing and logs (logs are on by default
  /// in sentry_flutter 10).
  void configure(SentryFlutterOptions options) {
    options
      ..dsn = dsn
      ..environment = environment
      ..release = release
      ..tracesSampleRate = tracesSampleRate
      // Keep answers and player identity out of Sentry.
      ..sendDefaultPii = false;
  }
}

/// Runs the app, inside Sentry when a DSN was compiled in.
Future<void> runWithSentry(
  Widget Function() buildApp, {
  SentrySettings? settings,
}) async {
  final s = settings ?? SentrySettings.fromEnvironment();
  if (!s.enabled) {
    runApp(buildApp());
    return;
  }
  await SentryFlutter.init(
    s.configure,
    appRunner: () => runApp(SentryWidget(child: buildApp())),
  );
}
