import 'dart:ui';

/// The Intern office as an isometric grid (docs/art.md): an 8x8 floor of
/// 32x16 tiles with two 88 px walls along the back edges.
///
/// Tile `(col, row)`: `col` runs down-right along the right wall, `row` runs
/// down-left along the left wall. All positions are office art pixels on the
/// [width] x [height] canvas. `tool/office/walls.py` draws the walls with
/// the same numbers; change both together.
abstract final class OfficeGrid {
  static const int cols = 8;
  static const int rows = 8;
  static const double tileWidth = 32;
  static const double tileHeight = 16;
  static const double wallHeight = 88;

  /// The canvas the camera shows.
  static const double width = 272;
  static const double height = 240;

  /// The back corner of the floor, where the two walls meet.
  static const Offset origin = Offset(136, 100);

  /// The top vertex of tile (`col`, `row`).
  static Offset tileTop(num col, num row) => Offset(
    origin.dx + (col - row) * tileWidth / 2,
    origin.dy + (col + row) * tileHeight / 2,
  );

  /// The centre of tile (`col`, `row`): where something standing on it has
  /// its feet.
  static Offset tileCenter(num col, num row) =>
      tileTop(col, row).translate(0, tileHeight / 2);

  /// The floor line under pixel column `x` of the left wall (the same
  /// whole-pixel steps `walls.py` draws).
  static double leftWallFloorY(int x) =>
      origin.dy + ((origin.dx.toInt() - 1 - x) ~/ 2);

  /// The floor line under pixel column `x` of the right wall.
  static double rightWallFloorY(int x) =>
      origin.dy + ((x - origin.dx.toInt()) ~/ 2);
}
