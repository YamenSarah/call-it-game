import 'package:app/office/models/facing.dart';
import 'package:app/office/models/office_spot.dart';
import 'package:app/office/models/tile.dart';

/// Who can be on stage in the office.
enum Actor {
  /// The player's character.
  intern('intern'),

  /// The senior resident: clipboard, questions.
  resident('resident'),

  /// The night nurse.
  nurse('nurse');

  new(this.sheet);

  /// The character sheet under `assets/images/office/characters/`.
  final String sheet;
}

/// Looping poses a character can hold. One a sheet lacks falls back to
/// [idle], so scripts can be written before every animation exists.
abstract final class Pose {
  static const String idle = 'idle';
  static const String walk = 'walk';
  static const String talk = 'talk';
  static const String drink = 'drink';
  static const String type = 'type';
  static const String read = 'read';
  static const String yawn = 'yawn';
  static const String pager = 'pager';
  static const String facepalm = 'facepalm';
}

/// One step of an office scene. A scene is a list of these played in
/// order; the director (a Flame component) runs them. Scripts are plain
/// data so they can be checked without Flame.
sealed class SceneStep {
  const new();
}

/// Puts [actor] on stage at [tile].
final class Enter extends SceneStep {
  const new(this.actor, this.tile, this.facing);

  new at(Actor actor, OfficeSpot spot) : this(actor, spot.tile, spot.facing);

  final Actor actor;
  final Tile tile;
  final Facing facing;
}

/// Walks [actor] to [tile], tile by tile, then turns them to [facing].
/// The scene waits for the arrival unless [wait] is false.
final class WalkTo extends SceneStep {
  const new(this.actor, this.tile, {this.facing, this.wait = true});

  new spot(Actor actor, OfficeSpot spot, {bool wait = true})
    : this(actor, spot.tile, facing: spot.facing, wait: wait);

  final Actor actor;
  final Tile tile;
  final Facing? facing;
  final bool wait;
}

/// Turns [actor] on the spot.
final class Face extends SceneStep {
  const new(this.actor, this.facing);

  final Actor actor;
  final Facing facing;
}

/// A speech bubble over [actor] for [seconds]; the scene waits for it.
final class Say extends SceneStep {
  const new(this.actor, this.text, {this.seconds = 2.2});

  final Actor actor;
  final String text;
  final double seconds;
}

/// A message bubble over a piece of furniture (a pager on the desk, the
/// coffee machine, the PC); the scene waits for it.
final class Sign extends SceneStep {
  const new(this.piece, this.text, {this.icon, this.seconds = 1.8});

  /// The furniture's image name in `OfficeLayout`.
  final String piece;
  final String text;

  /// A pixel icon shown before the text.
  final String? icon;
  final double seconds;
}

/// A small icon bubble over [actor]'s head. Does not hold the scene up.
final class Emote extends SceneStep {
  const new(this.actor, this.icon, {this.seconds = 2});

  final Actor actor;
  final String icon;
  final double seconds;
}

/// [actor] holds [pose] for [seconds] (the scene waits), then stands idle.
final class Act extends SceneStep {
  const new(this.actor, this.pose, {required this.seconds});

  final Actor actor;
  final String pose;
  final double seconds;
}

/// Nothing happens for [seconds].
final class Pause extends SceneStep {
  const new(this.seconds);

  final double seconds;
}

/// Walks [actor] out through the door and takes them off stage.
final class Leave extends SceneStep {
  const new(this.actor, {this.wait = false});

  final Actor actor;
  final bool wait;
}
