import 'package:flutter/foundation.dart';

/// The floor area something stands on, in tile units: from (`c0`, `r0`) to
/// (`c1`, `r1`). Furniture covers whole tiles; a character is a small box
/// around their feet that moves smoothly as they walk.
@immutable
class IsoBox {
  const new(this.c0, this.r0, this.c1, this.r1);

  /// A character standing at the tile-space point (`col`, `row`).
  const new around(double col, double row, {double half = 0.2})
    : c0 = col - half,
      r0 = row - half,
      c1 = col + half,
      r1 = row + half;

  final double c0;
  final double r0;
  final double c1;
  final double r1;

  double get _sum => c0 + r0 + c1 + r1;

  @override
  String toString() => 'IsoBox($c0, $r0, $c1, $r1)';
}

/// Draw order for an isometric room, the way a tile-based RPG does it:
/// things are compared by the floor they stand on, not by a screen
/// position, so a tall or wide piece never pops in front of someone
/// standing in front of it. `tool/office/render_map.py` uses the same
/// rule.
abstract final class IsoDepth {
  /// Whether [a] is drawn after (in front of) [b].
  ///
  /// The camera looks from the front corner, so [a] is in front when it
  /// starts past [b]'s far edge along either floor axis. Two boxes that
  /// are each past the other on one axis do not overlap on screen in a
  /// way that matters; the one further forward overall wins.
  static bool isInFront(IsoBox a, IsoBox b) {
    final aFront = a.c0 >= b.c1 || a.r0 >= b.r1;
    final bFront = b.c0 >= a.c1 || b.r0 >= a.r1;
    if (aFront != bFront) return aFront;
    return a._sum > b._sum;
  }

  /// The indexes of [boxes] back to front: each step takes a box that is
  /// in front of none of the boxes still left.
  static List<int> backToFront(List<IsoBox> boxes) {
    final left = [for (var i = 0; i < boxes.length; i++) i];
    final order = <int>[];
    while (left.isNotEmpty) {
      var pick = left.first;
      var found = false;
      for (final candidate in left) {
        final blocked = left.any(
          (other) =>
              other != candidate && isInFront(boxes[candidate], boxes[other]),
        );
        if (!blocked) {
          pick = candidate;
          found = true;
          break;
        }
      }
      if (!found) {
        // A cycle (three pieces each in front of the next): take the one
        // furthest back overall.
        pick = left.reduce((a, b) => boxes[a]._sum <= boxes[b]._sum ? a : b);
      }
      left.remove(pick);
      order.add(pick);
    }
    return order;
  }
}
