import 'package:app/settings/data/settings_repository.dart';
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

final class SettingsState extends Equatable {
  const new({this.reducedMotion = false});

  /// Skip the office scenes and keep the intern still.
  final bool reducedMotion;

  @override
  List<Object?> get props => [reducedMotion];
}

/// The player's settings. Storage problems never get in the way: a setting
/// that can't be read is its default, one that can't be saved still applies
/// for this session.
class SettingsCubit extends Cubit<SettingsState> {
  new({required this._repository}) : super(const SettingsState());

  final SettingsRepository _repository;

  Future<void> load() async {
    try {
      final reducedMotion = await _repository.loadReducedMotion();
      emit(SettingsState(reducedMotion: reducedMotion));
    } on Object {
      // Private windows can refuse storage; the defaults are fine.
    }
  }

  Future<void> setReducedMotion({required bool value}) async {
    emit(SettingsState(reducedMotion: value));
    try {
      await _repository.saveReducedMotion(value: value);
    } on Object {
      // Applies for this session only.
    }
  }
}
