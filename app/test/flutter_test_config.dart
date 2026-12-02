import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Runs before every test file. Loads real fonts so goldens show readable
/// text instead of the test font's solid blocks, which makes golden diffs
/// reviewable in PRs.
///
/// Roboto and Material Icons come from the Flutter SDK's own cache (pinned by
/// the SDK version CI uses), so no large font files live in the repo. The
/// emoji font is a tiny subset of Noto Color Emoji with only the share-grid
/// glyphs (test/fonts/README.md). Goldens are rendered on Linux, like CI;
/// other platforms may anti-alias differently.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await _loadFonts();
  await testMain();
}

Future<void> _loadFonts() async {
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot == null) {
    throw StateError('FLUTTER_ROOT is not set; run tests with flutter test.');
  }
  final materialFonts = '$flutterRoot/bin/cache/artifacts/material_fonts';
  await _load('Roboto', [
    for (final weight in ['Light', 'Regular', 'Medium', 'Bold'])
      '$materialFonts/Roboto-$weight.ttf',
  ]);
  await _load('MaterialIcons', ['$materialFonts/MaterialIcons-Regular.otf']);
  await _load('NotoColorEmoji', ['test/fonts/NotoColorEmoji-subset.ttf']);
  // The game's own fonts, as the app bundles them.
  for (final size in [10, 15, 20]) {
    await _load('Jersey$size', ['assets/fonts/Jersey$size.ttf']);
  }
  await _load('Nunito', ['assets/fonts/Nunito.ttf']);
}

Future<void> _load(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    final bytes = File(path).readAsBytesSync();
    loader.addFont(Future.syncValue(ByteData.sublistView(bytes)));
  }
  await loader.load();
}
