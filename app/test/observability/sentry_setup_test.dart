import 'package:app/observability/sentry_setup.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SentrySettings.parse', () {
    test('is off with no DSN and defaults to development', () {
      final s = SentrySettings.parse(
        dsn: '',
        environment: '',
        release: '',
        tracesSampleRate: '',
      );
      expect(s.enabled, isFalse);
      expect(s.environment, 'development');
      expect(s.release, isNull);
      expect(s.tracesSampleRate, 1);
    });

    test('keeps compiled-in values', () {
      final s = SentrySettings.parse(
        dsn: 'https://key@o1.ingest.sentry.io/1',
        environment: 'staging',
        release: 'abc123',
        tracesSampleRate: '0.2',
      );
      expect(s.enabled, isTrue);
      expect(s.environment, 'staging');
      expect(s.release, 'abc123');
      expect(s.tracesSampleRate, 0.2);
    });

    test('ignores an out-of-range sample rate', () {
      final s = SentrySettings.parse(
        dsn: '',
        environment: '',
        release: '',
        tracesSampleRate: '7',
      );
      expect(s.tracesSampleRate, 1);
    });
  });
}
