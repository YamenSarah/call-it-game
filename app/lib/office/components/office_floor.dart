import 'dart:ui';

import 'package:app/office/office_game.dart';
import 'package:flame/components.dart';

/// The floor: the map's tile layer, drawn back to front in one component.
class OfficeFloor extends PositionComponent with HasGameReference<OfficeGame> {
  new() : super(priority: OfficeGame.floorPriority);

  final List<Sprite> _sprites = [];
  final List<Vector2> _positions = [];
  final Paint _paint = Paint()..filterQuality = FilterQuality.none;

  int get tileCount => _positions.length;

  @override
  void onLoad() {
    final sprites = <String, Sprite>{};
    for (final tile in game.map.floor) {
      _sprites.add(
        sprites[tile.image] ??= Sprite(game.images.fromCache(tile.image)),
      );
      _positions.add(Vector2(tile.topLeft.dx, tile.topLeft.dy));
    }
  }

  @override
  void render(Canvas canvas) {
    for (var i = 0; i < _positions.length; i++) {
      _sprites[i].render(
        canvas,
        position: _positions[i],
        overridePaint: _paint,
      );
    }
  }
}
