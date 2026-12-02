import 'dart:ui';

import 'package:app/office/office_game.dart';
import 'package:flame/components.dart';

/// The two back walls (plaster over honey wood wainscot): the map's image
/// layer, drawn by `tool/office/walls.py`.
class OfficeWalls extends SpriteComponent with HasGameReference<OfficeGame> {
  new()
    : super(
        priority: OfficeGame.wallPriority,
        paint: Paint()..filterQuality = FilterQuality.none,
      );

  @override
  void onLoad() {
    sprite = Sprite(game.images.fromCache(game.map.wallsImage));
    size = sprite!.srcSize.clone();
  }
}
