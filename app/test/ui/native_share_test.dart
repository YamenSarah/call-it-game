import 'package:app/ui/share/native_share.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('NativeShare', () {
    final copied = <String>[];

    setUp(() {
      copied.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.setData') {
              copied.add((call.arguments as Map)['text'] as String);
            }
            return null;
          });
    });

    tearDown(() {
      NativeShare.override = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    test('copies when there is no share sheet', () async {
      expect(await NativeShare.share('grid'), ShareOutcome.copied);
      expect(copied, ['grid']);
    });

    test('does not copy when the sheet opened', () async {
      NativeShare.override = (text, {withGameLink = false}) async =>
          ShareOutcome.shared;
      expect(await NativeShare.share('grid'), ShareOutcome.shared);
      expect(copied, isEmpty);
    });

    test('does not copy when the player closed the sheet', () async {
      NativeShare.override = (text, {withGameLink = false}) async =>
          ShareOutcome.dismissed;
      expect(await NativeShare.share('grid'), ShareOutcome.dismissed);
      expect(copied, isEmpty);
    });

    test('copies when the browser refused the sheet', () async {
      NativeShare.override = (text, {withGameLink = false}) async => null;
      expect(await NativeShare.share('grid'), ShareOutcome.copied);
      expect(copied, ['grid']);
    });

    test('fails quietly when the clipboard is refused too', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            SystemChannels.platform,
            (call) async => throw PlatformException(code: 'denied'),
          );
      expect(await NativeShare.share('grid'), ShareOutcome.failed);
    });
  });
}
