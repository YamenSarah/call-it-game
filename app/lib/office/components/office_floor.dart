import 'dart:ui';

import 'package:app/office/models/office_grid.dart';
import 'package:app/office/office_game.dart';
import 'package:flame/components.dart';

/// The floor: an 8x8 grid of 32x16 isometric parquet tiles, alternating two
/// mirrored tiles so the planks form a herringbone. Drawn back to front so
/// each tile's front edges are covered by its neighbours except at the room's
/// open front.
class OfficeFloor extends PositionComponent with HasGameReference<OfficeGame> {
  new() : super(priority: OfficeGame.floorPriority);

  static const List<String> tilePaths = [
    'office/floor_a.png',
    'office/floor_b.png',
  ];

  /// Where the top vertex of the tile's diamond sits in its 32x32 image.
  static final Vector2 _tileAnchor = Vector2(16, 12);

  final List<Sprite> _tiles = [];
  final List<Vector2> _positions = [];
  final List<int> _kinds = [];
  final Paint _paint = Paint()..filterQuality = FilterQuality.none;

  int get tileCount => _positions.length;

  @override
  Future<void> onLoad() async {
    for (final path in tilePaths) {
      _tiles.add(Sprite(game.images.fromCache(path)));
    }
    // Back to front: rows of constant col + row.
    for (
      var depth = 0;
      depth < OfficeGrid.cols + OfficeGrid.rows - 1;
      depth++
    ) {
      for (var col = 0; col < OfficeGrid.cols; col++) {
        final row = depth - col;
        if (row < 0 || row >= OfficeGrid.rows) continue;
        final top = OfficeGrid.tileTop(col, row);
        _positions.add(Vector2(top.dx, top.dy)..sub(_tileAnchor));
        _kinds.add((col + row).isEven ? 0 : 1);
      }
    }
  }

  @override
  void render(Canvas canvas) {
    for (var i = 0; i < _positions.length; i++) {
      _tiles[_kinds[i]].render(
        canvas,
        position: _positions[i],
        overridePaint: _paint,
      );
    }
  }
}
