import 'dart:collection';

import 'package:app/office/models/facing.dart';
import 'package:app/office/models/office_grid.dart';
import 'package:app/office/models/office_layout.dart';
import 'package:app/office/models/tile.dart';

/// Which office tiles can be walked on, and the way between two of them.
/// Furniture footprints from [OfficeLayout] block; rugs do not.
abstract final class OfficeMap {
  /// Tiles under furniture.
  static final Set<Tile> blocked = {
    for (final piece in OfficeLayout.pieces)
      if (piece.mount == Mount.floor) ...piece.footprint,
  };

  static bool isWalkable(Tile tile) =>
      tile.isOnFloor && !blocked.contains(tile);

  /// Every tile a character can stand on.
  static final List<Tile> walkable = [
    for (var row = 0; row < OfficeGrid.rows; row++)
      for (var col = 0; col < OfficeGrid.cols; col++)
        if (isWalkable(Tile(col, row))) Tile(col, row),
  ];

  /// The shortest way from [from] to [to] in one-tile steps, without the
  /// start tile. Empty when they are the same tile or there is no way.
  ///
  /// Neighbours are tried in a fixed order and a path keeps going straight
  /// when it can, so walks look deliberate: long straight runs with few
  /// turns, like a character in a tile-based RPG.
  static List<Tile> findPath(Tile from, Tile to) {
    if (from == to || !isWalkable(to)) return const [];
    // Breadth-first from the goal, so each tile knows its distance to it.
    final distance = <Tile, int>{to: 0};
    final queue = Queue<Tile>()..add(to);
    while (queue.isNotEmpty) {
      final tile = queue.removeFirst();
      if (tile == from) break;
      for (final facing in Facing.values) {
        final next = tile.step(facing);
        if (distance.containsKey(next)) continue;
        if (next != from && !isWalkable(next)) continue;
        distance[next] = distance[tile]! + 1;
        queue.add(next);
      }
    }
    if (!distance.containsKey(from)) return const [];
    final path = <Tile>[];
    var tile = from;
    Facing? heading;
    while (tile != to) {
      final here = distance[tile]!;
      Facing? choice;
      for (final facing in [?heading, ...Facing.values]) {
        final next = tile.step(facing);
        if (distance[next] == here - 1) {
          choice = facing;
          break;
        }
      }
      // Unreachable: every tile with a distance has a closer neighbour.
      if (choice == null) return const [];
      heading = choice;
      tile = tile.step(choice);
      path.add(tile);
    }
    return path;
  }
}
