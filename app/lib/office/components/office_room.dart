import 'dart:ui';

import 'package:app/office/office_game.dart';
import 'package:flame/components.dart';

/// The Intern office background (art style A, cozy warm). Later ranks swap
/// this image for their own office.
class OfficeRoom extends SpriteComponent with HasGameReference<OfficeGame> {
  new()
    : super(
        size: Vector2(OfficeGame.logicalWidth, OfficeGame.logicalHeight),
        paint: Paint()..filterQuality = FilterQuality.none,
      );

  static const String assetPath = 'office/intern_office.png';

  @override
  Future<void> onLoad() async {
    sprite = Sprite(game.images.fromCache(assetPath));
  }
}
