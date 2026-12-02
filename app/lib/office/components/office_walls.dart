import 'dart:ui';

import 'package:app/office/models/office_grid.dart';
import 'package:app/office/office_game.dart';
import 'package:flame/components.dart';

/// The two back walls (plaster over honey wood wainscot), drawn by
/// `tool/office/walls.py` from the same grid numbers as [OfficeGrid].
class OfficeWalls extends SpriteComponent with HasGameReference<OfficeGame> {
  new()
    : super(
        size: Vector2(OfficeGrid.width, OfficeGrid.height),
        priority: OfficeGame.wallPriority,
        paint: Paint()..filterQuality = FilterQuality.none,
      );

  static const String assetPath = 'office/walls.png';

  @override
  Future<void> onLoad() async {
    sprite = Sprite(game.images.fromCache(assetPath));
  }
}
