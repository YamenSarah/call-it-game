import 'dart:collection';
import 'dart:ui';

import 'package:app/office/components/office_piece_sprite.dart';
import 'package:app/office/models/character_sheet.dart';
import 'package:app/office/models/facing.dart';
import 'package:app/office/models/iso_depth.dart';
import 'package:app/office/models/office_grid.dart';
import 'package:app/office/models/scene_script.dart';
import 'package:app/office/models/tile.dart';
import 'package:app/office/office_game.dart';
import 'package:flame/components.dart';

/// Someone in the office: the intern or a visitor. Stands on a tile, faces
/// one of the four grid directions and walks tile by tile along the grid,
/// like a character in a tile-based RPG. Each pose and direction is one row
/// of the character's sprite sheet.
///
/// Characters only act out what the scene director tells them. Nothing
/// here knows about cases, scores or rules.
class OfficeCharacter extends SpriteAnimationComponent
    with HasGameReference<OfficeGame>
    implements DepthSorted {
  new({required this.actor, required this._tile, required this._facing})
    : super(paint: Paint()..filterQuality = FilterQuality.none);

  /// Walking speed. One walk cycle is two steps, so the feet match the
  /// floor at [walkFramesPerTile].
  static const double tilesPerSecond = 2.4;
  static const double walkFramesPerTile = 3;

  final Actor actor;
  Tile _tile;
  Facing _facing;
  String _pose = Pose.idle;

  late CharacterSheet _sheet;
  final Map<String, SpriteAnimation> _animations = {};

  final Queue<Tile> _path = Queue();
  Tile? _next;
  double _progress = 0;
  Facing? _arriveFacing;
  VoidCallback? _onArrive;

  /// The tile the character stands on (while walking: the one just left).
  Tile get tile => _tile;
  Facing get facing => _facing;
  String get pose => _pose;
  bool get isWalking => _next != null || _path.isNotEmpty;

  /// The top of the head in art pixels, for bubbles.
  Vector2 get headTop =>
      _headTop
        ..setValues(position.x, position.y - (_sheet.feet.dy - _sheet.headTop));
  final Vector2 _headTop = Vector2.zero();

  /// Where the character is on the floor, in tiles: between two tiles
  /// while walking.
  double _col = 0;
  double _row = 0;

  @override
  IsoBox get depthBox => IsoBox.around(_col + 0.5, _row + 0.5);

  // Not async: the images are already loaded, and a visitor who enters
  // mid-scene must be ready on the very next tick.
  @override
  void onLoad() {
    _build();
    _placeOn(_tile);
    _show();
  }

  /// Draws the character from the game's current sheet for them again:
  /// the player picked another doctor. They keep their place and pose.
  void reskin() {
    if (!isLoaded) return;
    _build();
    animation = null;
    _show();
  }

  void _build() {
    _sheet = game.sheets[actor]!;
    final image = game.images.fromCache(game.imageFor(actor));
    final cell = Vector2(_sheet.cell.width, _sheet.cell.height);
    _animations.clear();
    for (final MapEntry(key: pose, value: animation)
        in _sheet.animations.entries) {
      for (final MapEntry(key: direction, value: row)
          in animation.rows.entries) {
        _animations['$pose/$direction'] = SpriteAnimation.fromFrameData(
          image,
          SpriteAnimationData.sequenced(
            amount: animation.frames,
            stepTime: pose == Pose.walk
                ? 1 / (tilesPerSecond * walkFramesPerTile)
                : 1 / animation.fps,
            textureSize: cell,
            texturePosition: Vector2(0, row * cell.y),
          ),
        );
      }
    }
    size = cell;
    anchor = Anchor(_sheet.feet.dx / cell.x, _sheet.feet.dy / cell.y);
  }

  @override
  void onMount() {
    super.onMount();
    game.sortDepth();
  }

  /// Puts the character on [tile] at once, standing idle.
  void teleport(Tile tile, Facing facing) {
    _path.clear();
    _next = null;
    _onArrive = null;
    _arriveFacing = null;
    _tile = tile;
    _facing = facing;
    _pose = Pose.idle;
    _placeOn(tile);
    _show();
  }

  void face(Facing facing) {
    if (isWalking) {
      _arriveFacing = facing;
      return;
    }
    _facing = facing;
    _show();
  }

  /// Holds [pose] (looping) until another pose or a walk replaces it.
  void hold(String pose) {
    if (isWalking) return;
    _pose = pose;
    _show();
  }

  /// Walks to [target] one tile at a time, around the furniture, then
  /// turns to [facing] and calls [onArrive]. A new walk replaces the old
  /// one once the current step is finished. Where there is no way, the
  /// character stays put and [onArrive] is still called, so a scene never
  /// hangs on a blocked walk.
  void walkTo(Tile target, {Facing? facing, VoidCallback? onArrive}) {
    final start = _next ?? _tile;
    _path
      ..clear()
      ..addAll(game.map.findPath(start, target));
    _arriveFacing = facing;
    _onArrive = onArrive;
    if (_next == null && _path.isEmpty) _arrive();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_next == null && _path.isEmpty) return;
    var travel = dt * tilesPerSecond;
    while (travel > 0) {
      if (_next == null) {
        if (_path.isEmpty) {
          _arrive();
          return;
        }
        _startStep(_path.removeFirst());
      }
      final left = 1 - _progress;
      if (travel < left) {
        _progress += travel;
        travel = 0;
      } else {
        travel -= left;
        _progress = 1;
      }
      _standAt(
        _tile.col + (_next!.col - _tile.col) * _progress,
        _tile.row + (_next!.row - _tile.row) * _progress,
      );
      if (_progress >= 1) {
        _tile = _next!;
        _next = null;
      }
    }
    if (_next == null && _path.isEmpty) _arrive();
  }

  void _startStep(Tile next) {
    final step = Facing.ofStep(next.col - _tile.col, next.row - _tile.row);
    if (step != null) _facing = step;
    _next = next;
    _progress = 0;
    _pose = Pose.walk;
    _show();
  }

  void _arrive() {
    _pose = Pose.idle;
    final facing = _arriveFacing;
    if (facing != null) _facing = facing;
    _arriveFacing = null;
    _show();
    final onArrive = _onArrive;
    _onArrive = null;
    onArrive?.call();
  }

  void _placeOn(Tile tile) =>
      _standAt(tile.col.toDouble(), tile.row.toDouble());

  /// Stands the character on the tile-space point (`col`, `row`) (a whole
  /// number is a tile) and keeps them behind what is in front of them and
  /// in front of what is behind.
  void _standAt(double col, double row) {
    _col = col;
    _row = row;
    final feet = OfficeGrid.tileCenter(col, row);
    // Whole art pixels, so the sprite never blurs between two.
    position.setValues(feet.dx.roundToDouble(), feet.dy.roundToDouble());
    if (isMounted) game.sortDepth();
  }

  void _show() {
    final next =
        _animations['$_pose/${_facing.sheetName}'] ??
        _animations['${Pose.idle}/${_facing.sheetName}'];
    if (next != null && !identical(next, animation)) animation = next;
  }
}
