/// Named places in the office where a character stands to do something.
/// The tile and the way they face there come from the Tiled map's `spots`
/// layer (`OfficeMap.spot`), so moving furniture in Tiled never means
/// touching a script. Every value here must be a point in that layer; a
/// test checks it.
enum OfficeSpot {
  /// The open floor in the middle of the room: where the intern rests.
  /// (The name is from when the office had a rug.)
  rug,

  /// At the shared computer counter, facing a workstation.
  desk,

  /// In front of the coffee counter.
  coffee,

  /// At the workstation on wheels, where the charts are.
  cabinet,

  /// At the row of staff lockers.
  locker,

  /// Looking up at the whiteboard with the patient list.
  board,

  /// At the printer, which is also the fax.
  papers,

  /// Beside the couch. (The name is from when there was a bookshelf.)
  bookshelf,

  /// Looking out of the window.
  window,

  /// Beside the snake plant.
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
