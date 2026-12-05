import 'dart:async';

import 'package:app/audio/sound_source.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:material_ui/material_ui.dart';

/// The game's sound effects (assets/audio, made by `tool/audio/convert.sh`
/// from the PixelLab sounds listed in docs/art.md). Each has its own
/// [volume] so they sit level with each other.
enum Sfx {
  /// Any button or tab.
  tap('tap', 0.45),

  /// A workup card played.
  cardFlip('card_flip', 0.9),

  /// A sheet (stats, settings, help) sliding up.
  sheet('sheet', 0.5),
  correct('correct', 0.6),
  wrong('wrong', 0.7),
  nearMiss('near_miss', 0.5),

  /// "Start shift" on the title screen.
  startShift('start_shift', 0.55),

  /// A page arriving in an office scene.
  pager('pager', 0.2),

  /// Someone in the office starts a line: a mumble, never words.
  talk('talk', 0.22);

  new(this.file, this.volume);

  final String file;
  final double volume;

  String get asset => 'audio/$file.mp3';
}

/// Plays the game's sounds. Sound is decoration: every method returns at
/// once and no failure (a blocked autoplay, a missing codec) ever reaches
/// the game.
abstract interface class SoundPlayer {
  /// Whether effects and music are on; the settings sheet sets these.
  void configure({required bool sound, required bool music});

  void play(Sfx sound);

  /// Starts the office music, looping. Does nothing if it is playing.
  void startMusic();

  /// Quiet while the tab or app is in the background.
  void setPaused({required bool paused});

  Future<void> dispose();
}

/// Makes the [SoundPlayer] available to the widgets under it. Without one
/// (a widget test, the UI gallery) everything is silent.
class SoundScope extends InheritedWidget {
  const new({required this.player, required super.child, super.key});

  final SoundPlayer player;

  static SoundPlayer of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<SoundScope>()?.player ??
      const SilentSoundPlayer();

  @override
  bool updateShouldNotify(SoundScope oldWidget) => player != oldWidget.player;
}

/// No sound at all.
class SilentSoundPlayer implements SoundPlayer {
  const new();

  @override
  void configure({required bool sound, required bool music}) {}

  @override
  void play(Sfx sound) {}

  @override
  void startMusic() {}

  @override
  void setPaused({required bool paused}) {}

  @override
  Future<void> dispose() async {}
}

/// The real thing, on `package:audioplayers`. One player per effect, made
/// the first time it sounds, so a repeat restarts it without loading again.
class AudioSoundPlayer implements SoundPlayer {
  static const String musicAsset = 'audio/office_night.mp3';
  static const double musicVolume = 0.28;

  final Map<Sfx, AudioPlayer> _effects = {};
  AudioPlayer? _music;
  bool _sound = true;
  bool _musicOn = true;
  bool _musicWanted = false;
  bool _paused = false;

  @override
  void configure({required bool sound, required bool music}) {
    _sound = sound;
    if (music == _musicOn) return;
    _musicOn = music;
    _syncMusic();
  }

  @override
  void play(Sfx sound) {
    // A tap is when a browser allows audio: retry music it refused.
    _syncMusic();
    if (!_sound || _paused) return;
    _quietly(() async {
      final player = _effects[sound] ??= AudioPlayer()
        ..setReleaseMode(ReleaseMode.stop).ignore();
      await player.stop();
      await player.play(soundSource(sound.asset), volume: sound.volume);
    });
  }

  @override
  void startMusic() {
    _musicWanted = true;
    _syncMusic();
  }

  @override
  void setPaused({required bool paused}) {
    _paused = paused;
    _syncMusic();
  }

  bool _musicPlaying = false;
  Future<void> _musicQueue = Future<void>.value();

  /// Brings the music in line with what is wanted. Changes queue up, so a
  /// pause that arrives while the track is still loading takes effect once
  /// it has, and a start the browser refused is tried again next time.
  void _syncMusic() {
    _musicQueue = _musicQueue.then((_) => _reconcileMusic());
  }

  Future<void> _reconcileMusic() async {
    final shouldPlay = _musicWanted && _musicOn && !_paused;
    if (shouldPlay == _musicPlaying) return;
    try {
      if (!shouldPlay) {
        _musicPlaying = false;
        await _music?.pause();
      } else if (_music case final player?) {
        await player.resume();
        _musicPlaying = true;
      } else {
        final player = AudioPlayer();
        try {
          await player.setReleaseMode(ReleaseMode.loop);
          await player.play(soundSource(musicAsset), volume: musicVolume);
        } on Object {
          player.dispose().ignore();
          rethrow;
        }
        _music = player;
        _musicPlaying = true;
      }
    } on Object {
      // Browsers refuse audio before the first tap; the next sync retries.
    }
  }

  void _quietly(Future<void> Function() action) {
    unawaited(
      action().catchError((Object _) {
        // Browsers refuse audio before the first tap; nothing to do.
      }),
    );
  }

  @override
  Future<void> dispose() async {
    for (final player in [..._effects.values, ?_music]) {
      await player.dispose();
    }
    _effects.clear();
    _music = null;
  }
}
