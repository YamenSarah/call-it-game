import 'dart:convert';
import 'dart:math' as math;

import 'package:app/office/bloc/office_cubit.dart';
import 'package:app/office/components/bubble.dart';
import 'package:app/office/components/office_character.dart';
import 'package:app/office/components/office_floor.dart';
import 'package:app/office/components/office_piece_sprite.dart';
import 'package:app/office/components/office_walls.dart';
import 'package:app/office/components/scene_director.dart';
import 'package:app/office/models/character_sheet.dart';
import 'package:app/office/models/facing.dart';
import 'package:app/office/models/idle_activity.dart';
import 'package:app/office/models/intro_scenario.dart';
import 'package:app/office/models/office_grid.dart';
import 'package:app/office/models/office_layout.dart';
import 'package:app/office/models/scene_script.dart';
import 'package:app/office/models/tile.dart';
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flame_bloc/flame_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// The Intern office: the home screen's scene. An isometric tile floor, two
/// walls, separate furniture sprites and animated characters, all
/// depth-sorted together.
///
/// The room is a stage, not a control surface. It plays an opening scene
/// ([IntroScenario]) and then the intern potters about ([IdleActivity]);
/// the player plays through the Flutter UI under it. The scene reads the
/// [OfficeCubit] and tells it when a scene ends. No game rules live here.
class OfficeGame extends FlameGame {
  new({required this.officeCubit, this.random})
    : super(
        camera: CameraComponent.withFixedResolution(
          width: logicalWidth,
          height: logicalHeight,
        ),
      );

  static const double logicalWidth = OfficeGrid.width;
  static const double logicalHeight = OfficeGrid.height;

  // Draw order: walls, floor, wall decor, rugs, then everything standing on
  // the floor by how far forward it is, then bubbles over all of it.
  static const int wallPriority = -4000;
  static const int floorPriority = -3000;
  static const int wallDecorPriority = -2000;
  static const int flatPriority = -1000;
  static const int bubblePriority = 100000;

  /// Priority for something standing with its front at screen `y`: further
  /// forward draws later.
  static int depthPriority(double y) => (y * 4).round();

  final OfficeCubit officeCubit;

  /// Picks the idle activities; tests pass a seeded one.
  final math.Random? random;

  /// Sprite sheet layouts by actor, loaded with the images.
  final Map<Actor, CharacterSheet> sheets = {};

  /// Who is on stage.
  final Map<Actor, OfficeCharacter> cast = {};

  final Map<String, OfficePieceSprite> _pieces = {};
  late final SceneDirector director;

  OfficeCharacter? get intern => cast[Actor.intern];

  /// Transparent, so the page background shows around the room.
  @override
  Color backgroundColor() => const Color(0x00000000);

  /// The bubble icons scenes and idle activities use.
  static const List<String> iconNames = [
    ...['angry', 'chart', 'coffee', 'dots', 'exclaim', 'monitor', 'moon'],
    ...['pager', 'sandwich', 'star', 'sweat', 'tired', 'trophy'],
    ...['watering_can', 'zzz'],
  ];

  @override
  Future<void> onLoad() async {
    await images.loadAll([
      OfficeWalls.assetPath,
      ...OfficeFloor.tilePaths,
      for (final piece in OfficeLayout.pieces) piece.assetPath,
      for (final actor in Actor.values) OfficeCharacter.imagePath(actor),
      for (final name in iconNames) 'icons/$name.png',
    ]);
    for (final actor in Actor.values) {
      final json = await assets.readFile(
        'images/office/characters/${actor.sheet}.json',
      );
      sheets[actor] = CharacterSheet.fromJson(
        jsonDecode(json) as Map<String, dynamic>,
      );
    }
    camera.viewfinder.anchor = Anchor.topLeft;
    for (final piece in OfficeLayout.pieces) {
      _pieces[piece.name] = OfficePieceSprite(piece);
    }
    await world.addAll([OfficeWalls(), OfficeFloor(), ..._pieces.values]);
    director = SceneDirector(random: random);
    await world.add(
      FlameBlocProvider<OfficeCubit, OfficeState>.value(
        value: officeCubit,
        children: [director],
      ),
    );
  }

  /// Puts [actor] on stage at [tile], or moves them there at once.
  void place(Actor actor, Tile tile, Facing facing) {
    final character = cast[actor];
    if (character != null) {
      character.teleport(tile, facing);
      return;
    }
    final entering = OfficeCharacter(actor: actor, tile: tile, facing: facing);
    cast[actor] = entering;
    // Added on the next tick; nothing waits for it.
    // ignore: discarded_futures
    world.add(entering);
  }

  /// Takes [actor] off stage.
  void exit(Actor actor) => cast.remove(actor)?.removeFromParent();

  /// Everyone but the intern leaves at once.
  void clearVisitors() {
    for (final actor in Actor.values) {
      if (actor != Actor.intern) exit(actor);
    }
  }

  final List<Bubble> _bubbles = [];

  void addBubble(Bubble bubble) {
    _bubbles.removeWhere((old) {
      if (old.remaining <= 0) return true;
      if (bubble.owner == null || old.owner != bubble.owner) return false;
      old.removeFromParent();
      return true;
    });
    _bubbles.add(bubble);
    // Added on the next tick; nothing waits for it.
    // ignore: discarded_futures
    world.add(bubble);
  }

  void clearBubbles() {
    for (final bubble in _bubbles) {
      bubble.removeFromParent();
    }
    _bubbles.clear();
  }

  /// The point just above the furniture image named [piece], where its
  /// bubbles go; null for a name the layout does not have.
  Vector2? topOfPiece(String piece) {
    final sprite = _pieces[piece];
    if (sprite == null) return null;
    return Vector2(sprite.position.x + sprite.size.x / 2, sprite.position.y);
  }
}
