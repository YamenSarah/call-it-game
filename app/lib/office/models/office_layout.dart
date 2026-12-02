import 'dart:ui';

import 'package:app/office/models/office_grid.dart';
import 'package:app/office/models/tile.dart';

/// Where a piece of the office goes.
enum Mount {
  /// Stands on the floor; depth-sorted with the intern by its front point.
  floor,

  /// Lies flat on the floor (a rug); always under everything that stands.
  flat,

  /// Hangs on the left or right wall; drawn over the wall, under the floor
  /// props. Its image is already sheared to the wall (`tool/office/props.py`).
  leftWall,
  rightWall,
}

/// One sprite in the office: furniture or decor.
class OfficePiece {
  /// A floor piece whose front-bottom point sits at the front corner of the
  /// footprint starting at tile (`col`, `row`), `cols` x `rows` tiles big.
  /// [nudge] fine-tunes the art onto the tiles.
  const new floor(
    this.name, {
    required int col,
    required int row,
    int cols = 1,
    int rows = 1,
    this.nudge = Offset.zero,
  }) : mount = Mount.floor,
       _a = col,
       _b = row,
       _c = cols,
       _d = rows;

  const new flat(
    this.name, {
    required int col,
    required int row,
    int cols = 1,
    int rows = 1,
  }) : mount = Mount.flat,
       nudge = Offset.zero,
       _a = col,
       _b = row,
       _c = cols,
       _d = rows;

  /// A wall piece whose back-end column is `along` pixels from the back
  /// corner (even, so its 2:1 steps match the wall's) and whose bottom is
  /// `up` pixels above the floor.
  const new wall(
    this.name, {
    required bool left,
    required int along,
    required int up,
  }) : mount = left ? Mount.leftWall : Mount.rightWall,
       nudge = Offset.zero,
       _a = along,
       _b = up,
       _c = 0,
       _d = 0;

  /// The image, `assets/images/office/<name>.png`.
  final String name;
  final Mount mount;
  final Offset nudge;

  final int _a;
  final int _b;
  final int _c;
  final int _d;

  String get assetPath => 'office/$name.png';

  /// Top-left corner of the image on the office canvas, for an image of
  /// [size] pixels.
  Offset topLeft(Size size) {
    switch (mount) {
      case Mount.floor || Mount.flat:
        final front = anchor;
        return Offset(front.dx - size.width / 2, front.dy - size.height) +
            nudge;
      case Mount.leftWall:
        // The back end is the image's right column; its pixels start at
        // the top of the unsheared art.
        final right = OfficeGrid.origin.dx.toInt() - 1 - _a;
        final artHeight = size.height - (size.width - 1) ~/ 2 - 1;
        return Offset(
          right - size.width + 1,
          OfficeGrid.leftWallFloorY(right) - _b - artHeight,
        );
      case Mount.rightWall:
        final left = OfficeGrid.origin.dx.toInt() + _a;
        final artHeight = size.height - (size.width - 1) ~/ 2 - 1;
        return Offset(
          left.toDouble(),
          OfficeGrid.rightWallFloorY(left) - _b - artHeight,
        );
    }
  }

  /// The tiles a floor piece stands on. Characters walk around them.
  List<Tile> get footprint => [
    if (mount == Mount.floor)
      for (var col = _a; col < _a + _c; col++)
        for (var row = _b; row < _b + _d; row++) Tile(col, row),
  ];

  /// For floor pieces, the front corner of the footprint: what a character
  /// is compared with for depth.
  Offset get anchor => switch (mount) {
    Mount.floor || Mount.flat => OfficeGrid.tileTop(_a + _c, _b + _d),
    _ => Offset.zero,
  };
}

/// The Intern office, back to front. Left wall: window over the desk, the
/// league board further forward. Right wall: case file cabinet, coffee,
/// locker, clock and the door.
abstract final class OfficeLayout {
  static const List<OfficePiece> pieces = [
    // On the walls.
    OfficePiece.wall('window', left: true, along: 8, up: 32),
    OfficePiece.wall('board', left: true, along: 66, up: 36),
    OfficePiece.wall('clock', left: false, along: 40, up: 44),
    OfficePiece.wall('door', left: false, along: 82, up: 0),

    // On the floor.
    OfficePiece.flat('rug', col: 3, row: 3, cols: 2, rows: 2),
    OfficePiece.floor('snake_plant', col: 0, row: 0),
    OfficePiece.floor('filing_cabinet', col: 1, row: 0),
    OfficePiece.floor('coffee_table', col: 3, row: 0),
    OfficePiece.floor('locker', col: 4, row: 0),
    OfficePiece.floor('desk', col: 0, row: 2, cols: 2, rows: 2),
    OfficePiece.floor('chair', col: 2, row: 3),
    OfficePiece.floor('trash_bin', col: 0, row: 4),
    OfficePiece.floor('paper_stack', col: 0, row: 5),
    OfficePiece.floor('ficus', col: 0, row: 7),
  ];
}
