import 'dart:convert';
import 'dart:math' as math;

import 'package:app/audio/sound_player.dart';
import 'package:app/avatar/models/doctor.dart';
import 'package:app/office/bloc/office_cubit.dart';
import 'package:app/office/components/bubble.dart';
import 'package:app/office/components/office_character.dart';
import 'package:app/office/components/office_floor.dart';
import 'package:app/office/components/office_piece_sprite.dart';
import 'package:app/office/components/office_walls.dart';
import 'package:app/office/components/scene_director.dart';
import 'package:app/office/models/character_sheet.dart';
import 'package:app/office/models/idle_activity.dart';
import 'package:app/office/models/intro_scenario.dart';
import 'package:app/office/models/iso_depth.dart';
import 'package:app/office/models/office_grid.dart';
import 'package:app/office/models/office_map.dart';
import 'package:app/office/models/office_spot.dart';
import 'package:app/office/models/scene_script.dart';
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flame_bloc/flame_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// The Intern office: the home screen's scene. The room is a Tiled map
/// ([OfficeMap]): an isometric tile floor, two walls, furniture sprites and
/// animated characters, depth-sorted together by the floor they stand on
/// ([IsoDepth]), the way a tile-based RPG does it.
///
/// The room is a stage, not a control surface. It plays an opening scene
/// ([IntroScenario]) and then the intern potters about ([IdleActivity]);
/// the player plays through the Flutter UI under it. The scene reads the
/// [OfficeCubit] and tells it when a scene ends. No game rules live here.
class OfficeGame extends FlameGame {
  new({
    required this.officeCubit,
    this.random,
    this.sound = const SilentSoundPlayer(),
    this._doctor = Doctor.fallback,
  }) : super(
         camera: CameraComponent.withFixedResolution(
           width: logicalWidth,
           height: logicalHeight,
         ),
       );

  static const double logicalWidth = OfficeGrid.width;
  static const double logicalHeight = OfficeGrid.height;

  /// The room's Tiled map, under `assets/`.
  static const String mapPath = 'maps/intern_office.tmj';

  // Draw order: walls, floor, wall decor, rugs, then everything standing on
  // the floor back to front ([sortDepth]), then bubbles over all of it.
  static const int wallPriority = -4000;
  static const int floorPriority = -3000;
  static const int wallDecorPriority = -2000;
  static const int flatPriority = -1000;
  static const int bubblePriority = 100000;

  final OfficeCubit officeCubit;

  /// Pages and mumbles in the scenes. Silent in tests.
  final SoundPlayer sound;

  /// Picks the idle activities; tests pass a seeded one.
  final math.Random? random;

  /// Who the intern is: the doctor the player picked. The intern is
  /// drawn as them once their sheet has loaded.
  Doctor get doctor => _doctor;
  Doctor _doctor;

  /// The doctor the intern is drawn as now: [sheets] and [imageFor] always
  /// agree on them. Null until [onLoad] has loaded the first one.
  Doctor? _shown;

  /// Layouts of the doctors loaded so far (their images are in [images]).
  final Map<Doctor, CharacterSheet> _doctorSheets = {};

  Future<void> _load(Doctor doctor) async {
    if (_doctorSheets.containsKey(doctor)) return;
    await images.load(doctor.sheetImage);
    _doctorSheets[doctor] = CharacterSheet.fromJson(
      jsonDecode(await assets.readFile(doctor.sheetLayout))
          as Map<String, dynamic>,
    );
  }

  /// The sprite sheet image of [actor], under `assets/images/`.
  String imageFor(Actor actor) => actor == Actor.intern
      ? (_shown ?? _doctor).sheetImage
      : 'office/characters/${actor.sheet}.png';

  /// Swaps the intern for [doctor], where they stand and mid-whatever they
  /// were doing, once their sheet has loaded. Before the first sheet has
  /// loaded it only changes who [onLoad] loads.
  Future<void> setDoctor(Doctor doctor) async {
    _doctor = doctor;
    if (_shown == null) return;
    await _show(doctor);
  }

  /// Loads [doctor]'s sheet and draws the intern as them, unless a newer
  /// pick has landed meanwhile.
  Future<void> _show(Doctor doctor) async {
    await _load(doctor);
    if (_doctor != doctor || _shown == doctor) return;
    _shown = doctor;
    sheets[Actor.intern] = _doctorSheets[doctor]!;
    cast[Actor.intern]?.reskin();
  }

  /// Sprite sheet layouts by actor, loaded with the images.
  final Map<Actor, CharacterSheet> sheets = {};

  /// Who is on stage.
  final Map<Actor, OfficeCharacter> cast = {};

  /// The room: layout, spots and paths.
  late final OfficeMap map;

  final Map<String, OfficePieceSprite> _pieces = {};
  late final SceneDirector director;

  OfficeCharacter? get intern => cast[Actor.intern];

  /// Transparent, so the page background shows around the room.
  @override
  Color backgroundColor() => const Color(0x00000000);

  /// The bubble icons scenes and idle activities use.
  static const List<String> iconNames = [
    ...['angry', 'chart', 'coffee', 'dots', 'exclaim', 'monitor', 'moon'],
    ...['pager', 'phone', 'pizza', 'sandwich', 'star', 'sweat', 'tired'],
    ...['trophy', 'watering_can', 'zzz'],
  ];

  @override
  Future<void> onLoad() async {
    map = OfficeMap.fromTiled(
      jsonDecode(await assets.readFile(mapPath)) as Map<String, dynamic>,
    );
    await images.loadAll([
      ...map.images,
      for (final name in iconNames) 'icons/$name.png',
    ]);
    for (final actor in Actor.values) {
      if (actor == Actor.intern) continue;
      final image = imageFor(actor);
      await images.load(image);
      sheets[actor] = CharacterSheet.fromJson(
        jsonDecode(
          await assets.readFile('images/office/characters/${actor.sheet}.json'),
        ) as Map<String, dynamic>,
      );
    }
    // The intern: whoever is picked by the time their sheet is in. From
    // here on a new pick loads itself ([setDoctor]).
    var first = _doctor;
    await _load(first);
    while (_doctor != first) {
      first = _doctor;
      await _load(first);
    }
    _shown = first;
    sheets[Actor.intern] = _doctorSheets[first]!;
    camera.viewfinder.anchor = Anchor.topLeft;
    for (final piece in map.pieces) {
      _pieces[piece.name] = OfficePieceSprite(piece);
    }
    await world.addAll([OfficeWalls(), OfficeFloor(), ..._pieces.values]);
    sortDepth();
    director = SceneDirector(random: random);
    await world.add(
      FlameBlocProvider<OfficeCubit, OfficeState>.value(
        value: officeCubit,
        children: [director],
      ),
    );
  }

  /// Gives everything standing on the floor its place in the draw order.
  /// Characters call this as they move; with a dozen things in the room
  /// a full sort every step costs nothing.
  void sortDepth() {
    final standing = <PositionComponent>[
      for (final sprite in _pieces.values)
        if (sprite.piece.kind == PieceKind.standing) sprite,
      ...cast.values,
    ];
    final order = IsoDepth.backToFront([
      for (final component in standing) (component as DepthSorted).depthBox,
    ]);
    for (var place = 0; place < order.length; place++) {
      final component = standing[order[place]];
      if (component.priority != place) component.priority = place;
    }
  }

  /// Puts [actor] on stage at [spot], or moves them there at once.
  void place(Actor actor, OfficeSpot spot) {
    final (:tile, :facing) = map.spot(spot);
    final character = cast[actor];
    if (character != null) {
      character.teleport(tile, facing);
      return;
    }
    final entering = OfficeCharacter(actor: actor, tile: tile, facing: facing);
    cast[actor] = entering;
    sortDepth();
    // Added on the next tick; nothing waits for it.
    // ignore: discarded_futures
    world.add(entering);
  }

  /// Takes [actor] off stage.
  void exit(Actor actor) {
    cast.remove(actor)?.removeFromParent();
    sortDepth();
  }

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

  /// The point just above the piece of the room named [piece], where its
  /// bubbles go; null for a name the map does not have.
  Vector2? topOfPiece(String piece) {
    final sprite = _pieces[piece];
    if (sprite == null) return null;
    return Vector2(sprite.position.x, sprite.position.y - sprite.size.y);
  }
}
