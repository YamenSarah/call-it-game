import 'package:app/avatar/data/avatar_repository.dart';
import 'package:app/avatar/models/doctor.dart';
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

final class AvatarState extends Equatable {
  const new({this.doctor, this.loaded = false, this.answered = false});

  /// The doctor the player picked; null until they do.
  final Doctor? doctor;

  /// The device copy and the server have both been asked (or failed to
  /// answer), so nothing will change [doctor] by itself any more.
  final bool loaded;

  /// The server (or the device copy) answered, so a null [doctor] really
  /// means "never picked" and not "couldn't tell".
  final bool answered;

  /// Who stands in the office: the pick, or the original intern.
  Doctor get shown => doctor ?? Doctor.fallback;

  /// A first visit: ask the player to pick before the office.
  bool get needsPick => loaded && answered && doctor == null;

  @override
  List<Object?> get props => [doctor, loaded, answered];
}

/// The player's doctor. Loads from the device first, then the server, which
/// wins when they differ (a pick made on another device). A pick shows at
/// once; a failed save still applies for this session.
class AvatarCubit extends Cubit<AvatarState> {
  new({required this._repository}) : super(const AvatarState());

  final AvatarRepository _repository;

  /// The player picked this session; a slow [load] leaves the pick be.
  bool _picked = false;

  Future<void> load() async {
    Doctor? local;
    try {
      local = await _repository.cached();
    } on Object {
      // No storage: the server decides.
    }
    if (isClosed || _picked) return;
    if (local != null) emit(AvatarState(doctor: local, answered: true));
    Doctor? remote;
    var answered = true;
    try {
      remote = await _repository.fetch();
    } on Object {
      // Server down: the device copy if there is one, and no picker without
      // one (the player may well have picked before). Next visit asks again.
      remote = local;
      answered = local != null;
    }
    if (isClosed || _picked) return;
    if (remote == null && local != null) {
      // Picked here before the server knew this player: tell it now.
      remote = local;
      try {
        await _repository.save(local);
      } on Object {
        // Next visit tries again.
      }
      if (isClosed || _picked) return;
    }
    emit(AvatarState(doctor: remote, loaded: true, answered: answered));
  }

  Future<void> pick(Doctor doctor) async {
    _picked = true;
    emit(AvatarState(doctor: doctor, loaded: true, answered: true));
    try {
      await _repository.save(doctor);
    } on Object {
      // Applies for this session; the device copy may still have it.
    }
  }
}
