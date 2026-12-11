import 'package:app/settings/data/settings_repository.dart';
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

final class SettingsState extends Equatable {
  const new({
    this.reducedMotion = false,
    this.sound = true,
    this.music = true,
    this.tourSeen = false,
    this.welcomeSeen = false,
    this.loaded = false,
  });

  /// Skip the office scenes and keep the intern still.
  final bool reducedMotion;

  /// Sound effects.
  final bool sound;

  /// The office music.
  final bool music;

  /// The first-shift tour has been shown.
  final bool tourSeen;

  /// The welcome sheet has been shown.
  final bool welcomeSeen;

  /// Stored settings have been read (or failed to), so the values are the
  /// player's own and not just defaults.
  final bool loaded;

  bool operator [](Setting setting) => switch (setting) {
    Setting.reducedMotion => reducedMotion,
    Setting.sound => sound,
    Setting.music => music,
    Setting.tourSeen => tourSeen,
    Setting.welcomeSeen => welcomeSeen,
  };

  SettingsState _with(Setting setting, {required bool value}) => SettingsState(
    reducedMotion: setting == Setting.reducedMotion ? value : reducedMotion,
    sound: setting == Setting.sound ? value : sound,
    music: setting == Setting.music ? value : music,
    tourSeen: setting == Setting.tourSeen ? value : tourSeen,
    welcomeSeen: setting == Setting.welcomeSeen ? value : welcomeSeen,
    loaded: loaded,
  );

  SettingsState _loaded() => SettingsState(
    reducedMotion: reducedMotion,
    sound: sound,
    music: music,
    tourSeen: tourSeen,
    welcomeSeen: welcomeSeen,
    loaded: true,
  );

  @override
  List<Object?> get props => [
    reducedMotion,
    sound,
    music,
    tourSeen,
    welcomeSeen,
    loaded,
  ];
}

/// The player's settings. Storage problems never get in the way: a setting
/// that can't be read is its default, one that can't be saved still applies
/// for this session.
class SettingsCubit extends Cubit<SettingsState> {
  new({required this._repository}) : super(const SettingsState());

  final SettingsRepository _repository;

  /// Settings the player changed this session; a slow [load] leaves them be.
  final Set<Setting> _changed = {};

  Future<void> load() async {
    for (final setting in Setting.values) {
      try {
        final value = await _repository.load(setting);
        if (isClosed) return;
        if (!_changed.contains(setting)) {
          emit(state._with(setting, value: value));
        }
      } on Object {
        // Private windows can refuse storage; the default is fine.
      }
    }
    if (!isClosed) emit(state._loaded());
  }

  Future<void> set(Setting setting, {required bool value}) async {
    _changed.add(setting);
    emit(state._with(setting, value: value));
    try {
      await _repository.save(setting, value: value);
    } on Object {
      // Applies for this session only.
    }
  }

  Future<void> setReducedMotion({required bool value}) =>
      set(Setting.reducedMotion, value: value);
}
