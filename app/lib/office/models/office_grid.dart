import 'dart:ui';

/// The size of the office scene (docs/art.md): an 8x8 floor of 64x32
/// isometric tiles with two 176 px walls along the back edges, on a
/// 544x480 canvas.
///
/// Tile `(col, row)`: `col` runs down-right along the right wall, `row` runs
/// down-left along the left wall. All positions are office art pixels.
/// The room itself (floor, furniture, spots) is the Tiled map
/// `assets/maps/intern_office.tmj`; a test checks the map against these
/// numbers, and `tool/office/walls.py` draws the walls with them.
abstract final class OfficeGrid {
  static const int cols = 8;
  static const int rows = 8;
  static const double tileWidth = 64;
  static const double tileHeight = 32;
  static const double wallHeight = 176;

  /// The canvas the camera shows.
  static const double width = 544;
  static const double height = 480;

  /// The back corner of the floor, where the two walls meet.
  static const Offset origin = Offset(272, 200);

  /// The canvas pixel of the tile-space point (`col`, `row`). Whole numbers
  /// are tile corners: (`col`, `row`) is the top vertex of that tile.
  static Offset project(num col, num row) => Offset(
    origin.dx + (col - row) * tileWidth / 2,
    origin.dy + (col + row) * tileHeight / 2,
  );

  /// The centre of tile (`col`, `row`): where something standing on it has
  /// its feet.
  static Offset tileCenter(num col, num row) => project(col + 0.5, row + 0.5);
}
