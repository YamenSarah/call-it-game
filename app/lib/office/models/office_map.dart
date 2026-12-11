import 'dart:collection';
import 'dart:ui';

import 'package:app/office/models/facing.dart';
import 'package:app/office/models/iso_depth.dart';
import 'package:app/office/models/office_spot.dart';
import 'package:app/office/models/tile.dart';

/// How a piece of the room is drawn.
enum PieceKind {
  /// Hangs on a wall: over the walls, under everything on the floor.
  wall,

  /// Lies flat on the floor (a rug): under everything that stands.
  flat,

  /// Stands on the floor: depth-sorted with the characters by its
  /// footprint, and blocks the tiles under it.
  standing,
}

/// One sprite of the room, from an object in the Tiled map.
class MapPiece {
  const new({
    required this.name,
    required this.image,
    required this.bottomCenter,
    required this.kind,
    this.box,
    this.flipped = false,
  });

  /// The object's name in Tiled; scripts point signs at it.
  final String name;

  /// The image, as Flame's image cache knows it (`office/desk.png`).
  final String image;

  /// Where the image's bottom centre sits on the canvas.
  final Offset bottomCenter;
  final PieceKind kind;

  /// The tiles a standing or flat piece covers.
  final IsoBox? box;

  /// Flipped horizontally in Tiled: the art is drawn mirrored, so a piece
  /// drawn for one wall can face the room from the other.
  final bool flipped;
}

/// A named place to stand, from the map's `spots` layer.
typedef MapSpot = ({Tile tile, Facing facing});

/// One floor tile image and where its top-left corner goes.
typedef FloorTile = ({String image, Offset topLeft});

/// A room read from a Tiled isometric map (`assets/maps/*.tmj`): what to
/// draw where, where characters can stand, and the way between two tiles.
///
/// The map is the single source for the room's layout. Edit it in Tiled;
/// `tool/office/render_map.py` renders the same file to a PNG without
/// Flutter. Layers, by name: `walls` (an image), `floor` (tiles),
/// `wall_decor` and `furniture` (tile objects) and `spots` (points).
/// Furniture objects carry `col`, `row`, `cols`, `rows` (the footprint) and
/// `flat`; spots carry `facing`.
class OfficeMap {
  new({
    required this.cols,
    required this.rows,
    required this.tileSize,
    required this.canvasSize,
    required this.origin,
    required this.wallsImage,
    required this.floor,
    required this.pieces,
    required this.spots,
  }) : blocked = {
         for (final piece in pieces)
           if (piece.kind == PieceKind.standing)
             for (var c = piece.box!.c0.toInt(); c < piece.box!.c1; c++)
               for (var r = piece.box!.r0.toInt(); r < piece.box!.r1; r++)
                 Tile(c, r),
       };

  factory fromTiled(Map<String, dynamic> json) {
    final cols = json['width'] as int;
    final rows = json['height'] as int;
    final tileWidth = (json['tilewidth'] as num).toDouble();
    final tileHeight = (json['tileheight'] as num).toDouble();
    final properties = _properties(json).cast<String, num>();
    // Tiled puts tile (0, 0)'s top vertex at x = rows * tileWidth / 2; the
    // canvas offset moves the map onto the scene's canvas.
    final origin = Offset(
      properties['canvasOffsetX']! + rows * tileWidth / 2,
      properties['canvasOffsetY']!.toDouble(),
    );
    Offset project(num col, num row) => Offset(
      origin.dx + (col - row) * tileWidth / 2,
      origin.dy + (col + row) * tileHeight / 2,
    );
    // An object's x and y run along the two floor axes, in tile heights.
    Offset objectPoint(Map<String, dynamic> object) => project(
      (object['x'] as num) / tileHeight,
      (object['y'] as num) / tileHeight,
    );

    final images = <int, String>{};
    for (final tileset in _maps(json['tilesets'])) {
      final first = tileset['firstgid'] as int;
      for (final tile in _maps(tileset['tiles'])) {
        images[first + (tile['id'] as int)] = _imagePath(
          tile['image'] as String,
        );
      }
    }
    final layers = {
      for (final layer in _maps(json['layers'])) layer['name'] as String: layer,
    };

    final floor = <FloorTile>[];
    final data = (layers['floor']!['data'] as List<dynamic>).cast<int>();
    // Back to front: diagonals of constant col + row.
    for (var depth = 0; depth < cols + rows - 1; depth++) {
      for (var col = 0; col < cols; col++) {
        final row = depth - col;
        if (row < 0 || row >= rows) continue;
        final image = images[data[row * cols + col]];
        if (image == null) continue;
        floor.add((
          image: image,
          topLeft: project(col, row).translate(-tileWidth / 2, 0),
        ));
      }
    }

    final pieces = <MapPiece>[
      for (final object in _maps(layers['wall_decor']!['objects']))
        MapPiece(
          name: object['name'] as String,
          image: images[_tileId(object)]!,
          flipped: _isFlipped(object),
          bottomCenter: objectPoint(object),
          kind: PieceKind.wall,
        ),
    ];
    for (final object in _maps(layers['furniture']!['objects'])) {
      final p = _properties(object);
      final col = (p['col']! as num).toDouble();
      final row = (p['row']! as num).toDouble();
      pieces.add(
        MapPiece(
          name: object['name'] as String,
          image: images[_tileId(object)]!,
          flipped: _isFlipped(object),
          bottomCenter: objectPoint(object),
          kind: (p['flat'] as bool? ?? false)
              ? PieceKind.flat
              : PieceKind.standing,
          box: IsoBox(
            col,
            row,
            col + (p['cols'] as num? ?? 1),
            row + (p['rows'] as num? ?? 1),
          ),
        ),
      );
    }

    final spots = <String, MapSpot>{};
    for (final object in _maps(layers['spots']!['objects'])) {
      spots[object['name'] as String] = (
        tile: Tile(
          (object['x'] as num) ~/ tileHeight,
          (object['y'] as num) ~/ tileHeight,
        ),
        facing: Facing.values.byName(
          _properties(object)['facing'] as String? ?? 'southWest',
        ),
      );
    }

    return OfficeMap(
      cols: cols,
      rows: rows,
      tileSize: Size(tileWidth, tileHeight),
      canvasSize: Size(
        properties['canvasWidth']!.toDouble(),
        properties['canvasHeight']!.toDouble(),
      ),
      origin: origin,
      wallsImage: _imagePath(layers['walls']!['image'] as String),
      floor: floor,
      pieces: pieces,
      spots: spots,
    );
  }

  /// Tiled keeps an object's flips in the top bits of its gid.
  static const int _flipBits = 0xE0000000;
  static const int _flipHorizontal = 0x80000000;

  static int _tileId(Map<String, dynamic> object) =>
      (object['gid'] as int) & ~_flipBits;

  static bool _isFlipped(Map<String, dynamic> object) =>
      ((object['gid'] as int) & _flipHorizontal) != 0;

  final int cols;
  final int rows;
  final Size tileSize;
  final Size canvasSize;

  /// The back corner of the floor on the canvas.
  final Offset origin;
  final String wallsImage;

  /// Floor tiles, back to front.
  final List<FloorTile> floor;
  final List<MapPiece> pieces;
  final Map<String, MapSpot> spots;

  /// Tiles under standing furniture.
  final Set<Tile> blocked;

  /// Every image the room needs.
  Set<String> get images => {
    wallsImage,
    for (final tile in floor) tile.image,
    for (final piece in pieces) piece.image,
  };

  /// Where [spot] is in this room.
  MapSpot spot(OfficeSpot spot) => spots[spot.name]!;

  bool isOnFloor(Tile tile) =>
      tile.col >= 0 && tile.row >= 0 && tile.col < cols && tile.row < rows;

  bool isWalkable(Tile tile) => isOnFloor(tile) && !blocked.contains(tile);

  /// Every tile a character can stand on.
  late final List<Tile> walkable = [
    for (var row = 0; row < rows; row++)
      for (var col = 0; col < cols; col++)
        if (isWalkable(Tile(col, row))) Tile(col, row),
  ];

  /// The shortest way from [from] to [to] in one-tile steps, without the
  /// start tile. Empty when they are the same tile or there is no way.
  ///
  /// Neighbours are tried in a fixed order and a path keeps going straight
  /// when it can, so walks look deliberate: long straight runs with few
  /// turns, like a character in a tile-based RPG.
  List<Tile> findPath(Tile from, Tile to) {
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

  static Iterable<Map<String, dynamic>> _maps(Object? list) =>
      (list as List<dynamic>? ?? const []).cast<Map<String, dynamic>>();

  static Map<String, Object?> _properties(Map<String, dynamic> object) => {
    for (final property in _maps(object['properties']))
      property['name'] as String: property['value'],
  };

  /// `../images/office/desk.png` (relative to the map) as Flame's image
  /// cache names it: `office/desk.png`.
  static String _imagePath(String path) =>
      path.substring(path.indexOf('images/') + 'images/'.length);
}
