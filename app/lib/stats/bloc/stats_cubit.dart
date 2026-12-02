import 'package:app/stats/data/stats_repository.dart';
import 'package:app/stats/models/player_stats.dart';
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

enum StatsStatus { initial, loading, ready, failure }

final class StatsState extends Equatable {
  const new({
    this.status = StatsStatus.initial,
    this.stats = const PlayerStats(),
  });

  final StatsStatus status;

  /// The last stats that loaded; empty until then.
  final PlayerStats stats;

  @override
  List<Object?> get props => [status, stats];
}

/// The player's stats and streak, for the office's streak chip and the
/// stats sheet. The server does all the counting; this only fetches.
class StatsCubit extends Cubit<StatsState> {
  new({required this._repository, DateTime Function()? now})
    : _now = now ?? DateTime.now,
      super(const StatsState());

  final StatsRepository _repository;
  final DateTime Function() _now;

  /// Fetches the stats again, keeping the old ones on screen meanwhile and
  /// if the fetch fails.
  Future<void> refresh() async {
    if (state.status == StatsStatus.loading) return;
    emit(StatsState(status: StatsStatus.loading, stats: state.stats));
    try {
      final stats = await _repository.fetch(_now());
      emit(StatsState(status: StatsStatus.ready, stats: stats));
    } on Object {
      emit(StatsState(status: StatsStatus.failure, stats: state.stats));
    }
  }
}
