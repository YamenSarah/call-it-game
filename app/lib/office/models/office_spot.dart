/// Named places in the office where a character stands to do something.
/// The tile and the way they face there come from the Tiled map's `spots`
/// layer (`OfficeMap.spot`), so moving furniture in Tiled never means
/// touching a script. Every value here must be a point in that layer; a
/// test checks it.
enum OfficeSpot {
  /// The middle of the rug: where the intern rests.
  rug,

  /// At the desk, facing the old PC.
  desk,

  /// In front of the coffee machine.
  coffee,

  /// At the filing cabinet with the case folders.
  cabinet,

  locker,

  /// Looking up at the league board.
  board,

  /// At the pile of outside records.
  papers,

  bookshelf,

  /// Looking out of the window.
  window,

  /// Beside the ficus.
  plant,

  /// Just inside the door: where visitors come in and leave.
  door,

  /// Where a visitor stands to talk to the intern: a tile or two away, so
  /// neither hides the other.
  visitor,

  /// Where someone stands to talk to the intern at the coffee machine.
  coffeeVisitor,

  /// A step out toward the front of the room.
  front,
}
