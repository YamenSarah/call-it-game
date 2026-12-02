import 'package:app/office/models/facing.dart';
import 'package:app/office/models/tile.dart';

/// Named places in the Intern office where a character stands to do
/// something, and the way they face there. Scripts and the idle routine
/// use these, so moving furniture means changing one line here.
enum OfficeSpot {
  /// The middle of the rug: where the intern rests.
  rug(Tile(4, 4), Facing.southWest),

  /// At the desk, facing the old PC.
  desk(Tile(2, 2), Facing.northWest),

  /// In front of the coffee machine.
  coffee(Tile(3, 1), Facing.northEast),

  /// At the filing cabinet with the case folders.
  cabinet(Tile(1, 1), Facing.northEast),

  locker(Tile(4, 1), Facing.northEast),

  /// Looking up at the league board.
  board(Tile(1, 5), Facing.northWest),

  /// Looking out of the window.
  window(Tile(0, 1), Facing.northWest),

  /// Beside the ficus.
  plant(Tile(1, 7), Facing.northWest),

  /// Just inside the door: where visitors come in and leave.
  door(Tile(6, 0), Facing.southWest),

  /// Where a visitor stands to talk to the intern on the rug: a tile
  /// apart, so neither hides the other.
  visitor(Tile(4, 2), Facing.southWest),

  /// A step out toward the front of the room.
  front(Tile(5, 5), Facing.southEast);

  new(this.tile, this.facing);

  final Tile tile;
  final Facing facing;
}
