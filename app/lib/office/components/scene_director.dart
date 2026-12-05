import 'dart:math' as math;

import 'package:app/audio/sound_player.dart';
import 'package:app/office/bloc/office_cubit.dart';
import 'package:app/office/components/bubble.dart';
import 'package:app/office/components/office_character.dart';
import 'package:app/office/models/idle_activity.dart';
import 'package:app/office/models/office_spot.dart';
import 'package:app/office/models/scene_script.dart';
import 'package:app/office/office_game.dart';
import 'package:flame/components.dart';
import 'package:flame_bloc/flame_bloc.dart';

/// Runs the office like a small stage: plays the opening scene the
/// [OfficeCubit] asks for, then keeps the intern busy with random
/// [IdleActivity]s for as long as the office is open.
///
/// A scene is a list of [SceneStep]s played in order. The director tells
/// the cubit when the opening scene is over; it never touches game rules.
class SceneDirector extends Component
    with
        HasGameReference<OfficeGame>,
        FlameBlocListenable<OfficeCubit, OfficeState> {
  new({math.Random? random}) : _random = random ?? math.Random();

  final math.Random _random;

  List<SceneStep> _steps = const [];
  int _index = 0;

  /// Seconds left on a step the scene is waiting for.
  double _wait = 0;

  /// The scene is waiting for a walk to finish.
  bool _walking = false;

  /// The pose to drop when the current wait ends.
  OfficeCharacter? _posing;

  bool _introPlaying = false;
  bool _still = false;
  int _run = -1;
  IdleActivity? _lastActivity;

  /// What the intern is doing between scenes, for tests.
  IdleActivity? get currentActivity => _introPlaying ? null : _lastActivity;
  bool get isIntroPlaying => _introPlaying;

  @override
  void onInitialState(OfficeState state) => onNewState(state);

  @override
  void onNewState(OfficeState state) {
    _still = state.reducedMotion;
    switch (state.phase) {
      case OfficePhase.closed:
        break;
      case OfficePhase.intro:
        if (state.run != _run) {
          _run = state.run;
          _reset(settle: false);
          _introPlaying = true;
          _steps = state.scenario.script;
        }
      case OfficePhase.idle:
        _run = state.run;
        // Skipped, or opened with nothing to play: settle the room.
        if (_introPlaying || game.cast.isEmpty || _still) _reset();
    }
  }

  /// Clears the stage: no bubbles, no visitors, the intern in the middle
  /// of the room.
  /// An opening scene places its own cast, so it passes [settle] false.
  void _reset({bool settle = true}) {
    _introPlaying = false;
    _steps = const [];
    _index = 0;
    _wait = 0;
    _walking = false;
    _posing = null;
    game
      ..clearBubbles()
      ..clearVisitors();
    if (settle) game.place(Actor.intern, OfficeSpot.rug);
  }

  @override
  void update(double dt) {
    if (_walking) return;
    if (_wait > 0) {
      _wait -= dt;
      if (_wait > 0) return;
      _posing?.hold(Pose.idle);
      _posing = null;
    }
    while (!_walking && _wait <= 0) {
      if (_index >= _steps.length) {
        if (!_nextScene()) return;
        continue;
      }
      _play(_steps[_index++]);
    }
  }

  /// Called when the current list of steps is done. Returns whether there
  /// is more to play.
  bool _nextScene() {
    if (_introPlaying) {
      _introPlaying = false;
      // A visitor a script forgot to send home walks out on their own.
      for (final actor in game.cast.keys.toList()) {
        if (actor != Actor.intern) _leave(actor);
      }
      bloc.introFinished();
    }
    if (_still || bloc.state.phase != OfficePhase.idle) {
      _steps = const [];
      _index = 0;
      return false;
    }
    final choices = [
      for (final activity in IdleActivity.values)
        if (activity != _lastActivity) activity,
    ];
    final activity = choices[_random.nextInt(choices.length)];
    _lastActivity = activity;
    _steps = activity.steps;
    _index = 0;
    // A breath between activities.
    _wait = 0.6 + _random.nextDouble();
    return true;
  }

  void _play(SceneStep step) {
    switch (step) {
      case Enter(:final actor, :final spot):
        game.place(actor, spot);
      case WalkTo(:final actor, :final spot, :final wait):
        final character = game.cast[actor];
        if (character == null) return;
        final (:tile, :facing) = game.map.spot(spot);
        _walking = wait;
        character.walkTo(
          tile,
          facing: facing,
          onArrive: wait ? () => _walking = false : null,
        );
      case Face(:final actor, :final facing):
        game.cast[actor]?.face(facing);
      case Say(:final actor, :final text, :final seconds):
        final character = game.cast[actor];
        if (character == null) return;
        game.addBubble(
          Bubble(
            kind: BubbleKind.speech,
            owner: actor,
            anchorAt: () => character.headTop,
            text: text,
            seconds: seconds,
          ),
        );
        character.hold(Pose.talk);
        game.sound.play(Sfx.talk);
        _posing = character;
        _wait = seconds + 0.25;
      case Sign(:final piece, :final text, :final icon, :final seconds):
        final top = game.topOfPiece(piece);
        if (top == null) return;
        if (icon == 'pager') game.sound.play(Sfx.pager);
        game.addBubble(
          Bubble(
            kind: BubbleKind.sign,
            owner: piece,
            anchorAt: () => top,
            text: text,
            icon: icon,
            seconds: seconds,
          ),
        );
        _wait = seconds + 0.25;
      case Emote(:final actor, :final icon, :final seconds):
        final character = game.cast[actor];
        if (character == null) return;
        game.addBubble(
          Bubble(
            kind: BubbleKind.emote,
            owner: actor,
            anchorAt: () => character.headTop,
            icon: icon,
            seconds: seconds,
          ),
        );
      case Act(:final actor, :final pose, :final seconds):
        final character = game.cast[actor];
        if (character == null) return;
        character.hold(pose);
        _posing = character;
        _wait = seconds;
      case Pause(:final seconds):
        _wait = seconds;
      case Leave(:final actor, :final wait):
        _leave(actor, wait: wait);
    }
  }

  /// Walks [actor] out through the door, if they are on stage. With [wait]
  /// the script holds until they are gone.
  void _leave(Actor actor, {bool wait = false}) {
    final character = game.cast[actor];
    if (character == null) return;
    // Before walkTo: with no path it arrives at once.
    _walking = wait;
    character.walkTo(
      game.map.spot(OfficeSpot.door).tile,
      onArrive: () {
        game.exit(actor);
        if (wait) _walking = false;
      },
    );
  }
}
