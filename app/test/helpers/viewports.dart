import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

/// The same five viewports Wordle VS layout-checks (visible area: screen
/// minus browser bars). Goldens render each screen at all of them.
enum TestViewport {
  iphoneSe(Size(375, 553)),
  iphone16(Size(393, 659)),
  androidSmall(Size(360, 640)),
  phoneLandscape(Size(844, 340)),
  chromebook(Size(1366, 657));

  new(this.size);

  final Size size;
}

extension ViewportTester on WidgetTester {
  /// Sets the test window to [viewport] at 1x and resets it after the test.
  void useViewport(TestViewport viewport) {
    view
      ..physicalSize = viewport.size
      ..devicePixelRatio = 1;
    addTearDown(view.reset);
  }
}
