import 'dart:ui';

import 'package:app/bedside/bedside_game.dart';
import 'package:flame/components.dart';

/// The ward background: bed, curtain, monitor, IV stand and bedside table.
/// One reusable room per ward; cases only swap the patient on top.
class WardRoom extends SpriteComponent with HasGameReference<BedsideGame> {
  new()
    : super(
        size: Vector2(BedsideGame.logicalWidth, BedsideGame.logicalHeight),
        paint: Paint()..filterQuality = FilterQuality.none,
      );

  static const String assetPath = 'bedside/ward_room.png';

  @override
  Future<void> onLoad() async {
    sprite = Sprite(game.images.fromCache(assetPath));
  }
}
