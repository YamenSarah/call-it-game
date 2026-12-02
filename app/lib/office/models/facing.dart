/// The four ways a character can face and step on the isometric grid.
/// Movement is tile by tile along these, never diagonal across tiles.
enum Facing {
  /// Down-right on screen: the next column.
  southEast(dCol: 1, dRow: 0, sheetName: 'south-east'),

  /// Down-left on screen: the next row.
  southWest(dCol: 0, dRow: 1, sheetName: 'south-west'),

  /// Up-left on screen, toward the left wall: the previous column.
  northWest(dCol: -1, dRow: 0, sheetName: 'north-west'),

  /// Up-right on screen, toward the right wall: the previous row.
  northEast(dCol: 0, dRow: -1, sheetName: 'north-east');

  new({required this.dCol, required this.dRow, required this.sheetName});

  final int dCol;
  final int dRow;

  /// The direction's name in the character sheets (PixelLab's).
  final String sheetName;

  /// The facing of a one-tile step, or null when the step is not to a
  /// neighbouring tile.
  static Facing? ofStep(int dCol, int dRow) {
    for (final facing in values) {
      if (facing.dCol == dCol && facing.dRow == dRow) return facing;
    }
    return null;
  }
}
