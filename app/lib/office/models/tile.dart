import 'package:app/office/models/facing.dart';
import 'package:app/office/models/office_grid.dart';
import 'package:flutter/foundation.dart';

/// One floor tile of the office: `col` runs down-right along the right
/// wall, `row` down-left along the left wall (see [OfficeGrid]).
@immutable
class Tile {
  const new(this.col, this.row);

  final int col;
  final int row;

  bool get isOnFloor =>
      col >= 0 && row >= 0 && col < OfficeGrid.cols && row < OfficeGrid.rows;

  /// The neighbouring tile one step that way.
  Tile step(Facing facing) => Tile(col + facing.dCol, row + facing.dRow);

  @override
  bool operator ==(Object other) =>
      other is Tile && other.col == col && other.row == row;

  @override
  int get hashCode => col * 31 + row;

  @override
  String toString() => 'Tile($col, $row)';
}
