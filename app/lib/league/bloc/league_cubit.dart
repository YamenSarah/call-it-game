import 'package:app/league/data/league_repository.dart';
import 'package:app/league/models/league.dart';
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

enum LeagueStatus { initial, loading, ready, failure }

final class LeagueState extends Equatable {
  const new({
    this.status = LeagueStatus.initial,
    this.leagues = const [],
    this.selected,
    this.period = LeaguePeriod.day,
    this.board,
    this.boardLoading = false,
    this.inviteCode,
    this.invite,
    this.busy = false,
    this.error,
  });

  /// Loading the player's leagues.
  final LeagueStatus status;
  final List<League> leagues;

  /// The code of the league whose board is showing.
  final String? selected;
  final LeaguePeriod period;

  /// The selected league's board for [period], once loaded.
  final LeagueBoard? board;
  final bool boardLoading;

  /// An invite link the player opened and has not answered yet.
  final String? inviteCode;

  /// What that invite is for, once the server has said.
  final LeagueInvite? invite;

  /// Creating, joining or leaving is in flight.
  final bool busy;

  /// The last thing that went wrong, worded for the player.
  final String? error;

  League? get selectedLeague {
    for (final league in leagues) {
      if (league.code == selected) return league;
    }
    return null;
  }

  /// The name the player went by last, to fill in the next form.
  String get lastName => leagues.isEmpty ? '' : leagues.first.you;

  LeagueState copyWith({
    LeagueStatus? status,
    List<League>? leagues,
    ValueGetter<String?>? selected,
    LeaguePeriod? period,
    ValueGetter<LeagueBoard?>? board,
    bool? boardLoading,
    ValueGetter<String?>? inviteCode,
    ValueGetter<LeagueInvite?>? invite,
    bool? busy,
    ValueGetter<String?>? error,
  }) => LeagueState(
    status: status ?? this.status,
    leagues: leagues ?? this.leagues,
    selected: selected != null ? selected() : this.selected,
    period: period ?? this.period,
    board: board != null ? board() : this.board,
    boardLoading: boardLoading ?? this.boardLoading,
    inviteCode: inviteCode != null ? inviteCode() : this.inviteCode,
    invite: invite != null ? invite() : this.invite,
    busy: busy ?? this.busy,
    error: error != null ? error() : this.error,
  );

  @override
  List<Object?> get props => [
    status,
    leagues,
    selected,
    period,
    board,
    boardLoading,
    inviteCode,
    invite,
    busy,
    error,
  ];
}

/// The player's leagues, the board on show and any invite they opened. The
/// server ranks the boards; this only fetches and sends what the player did.
class LeagueCubit extends Cubit<LeagueState> {
  new({required this._repository, String? inviteCode, DateTime Function()? now})
    : _now = now ?? DateTime.now,
      super(LeagueState(inviteCode: inviteCode));

  final LeagueRepository _repository;
  final DateTime Function() _now;

  /// The link to share for [code].
  Uri inviteLink(String code) => _repository.inviteLink(code);

  /// Fetches the player's leagues and any pending invite, then the board.
  Future<void> load() async {
    if (state.status == LeagueStatus.loading) return;
    emit(state.copyWith(status: LeagueStatus.loading));
    try {
      final leagues = await _repository.mine();
      final keep = leagues.any((league) => league.code == state.selected);
      emit(
        state.copyWith(
          status: LeagueStatus.ready,
          leagues: leagues,
          selected: () => keep ? state.selected : leagues.firstOrNull?.code,
        ),
      );
    } on Object {
      emit(state.copyWith(status: LeagueStatus.failure));
      // An invite can still be shown and joined without the list.
      await _loadInvite();
      return;
    }
    await _loadInvite();
    await _loadBoard();
  }

  /// The player opened an invite link (or pasted one) while playing.
  Future<void> openInvite(String code) async {
    emit(state.copyWith(inviteCode: () => code, invite: () => null));
    await _loadInvite();
  }

  Future<void> _loadInvite() async {
    final code = state.inviteCode;
    if (code == null || state.invite != null) return;
    // The server's form of a code: upper case, no spaces or dashes.
    final upper = code.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();
    if (state.leagues.any((league) => league.code == upper)) {
      // Already in it: just show that board.
      emit(state.copyWith(inviteCode: () => null, selected: () => upper));
      return;
    }
    try {
      final invite = await _repository.preview(code);
      if (state.inviteCode == code) emit(state.copyWith(invite: () => invite));
    } on Object catch (error) {
      emit(
        state.copyWith(
          inviteCode: () => null,
          error: () => _message(error, 'That invite link doesn’t work.'),
        ),
      );
    }
  }

  void dismissInvite() =>
      emit(state.copyWith(inviteCode: () => null, invite: () => null));

  void clearError() => emit(state.copyWith(error: () => null));

  /// Shows [code]'s board.
  Future<void> select(String code) async {
    if (code == state.selected) return;
    emit(state.copyWith(selected: () => code, board: () => null));
    await _loadBoard();
  }

  Future<void> choosePeriod(LeaguePeriod period) async {
    if (period == state.period) return;
    emit(state.copyWith(period: period, board: () => null));
    await _loadBoard();
  }

  /// Starts a league. Returns whether it worked.
  Future<bool> create({required String name, required String you}) =>
      _joining(() => _repository.create(name: name, you: you));

  /// Joins the invite the player opened, or a code they typed.
  Future<bool> join({required String you, String? code}) {
    final target = code ?? state.inviteCode;
    if (target == null) return Future.syncValue(false);
    return _joining(() => _repository.join(code: target, you: you));
  }

  Future<bool> _joining(Future<League> Function() request) async {
    if (state.busy) return false;
    emit(state.copyWith(busy: true, error: () => null));
    try {
      final league = await request();
      emit(
        state.copyWith(
          busy: false,
          status: LeagueStatus.ready,
          leagues: [
            league,
            ...state.leagues.where((each) => each.code != league.code),
          ],
          selected: () => league.code,
          board: () => null,
          inviteCode: () => null,
          invite: () => null,
        ),
      );
    } on Object catch (error) {
      emit(
        state.copyWith(
          busy: false,
          error: () => _message(error, 'Couldn’t reach the server.'),
        ),
      );
      return false;
    }
    await _loadBoard();
    return true;
  }

  /// Leaves [code]; the next league's board shows.
  Future<void> leave(String code) async {
    if (state.busy) return;
    emit(state.copyWith(busy: true, error: () => null));
    try {
      await _repository.leave(code);
    } on Object catch (error) {
      emit(
        state.copyWith(
          busy: false,
          error: () => _message(error, 'Couldn’t reach the server.'),
        ),
      );
      return;
    }
    final leagues = state.leagues.where((each) => each.code != code).toList();
    emit(
      state.copyWith(
        busy: false,
        leagues: leagues,
        selected: () => leagues.firstOrNull?.code,
        board: () => null,
      ),
    );
    await _loadBoard();
  }

  Future<void> _loadBoard() async {
    final code = state.selected;
    final period = state.period;
    if (code == null) return;
    emit(state.copyWith(boardLoading: true));
    try {
      final board = await _repository.board(code, period, _now());
      // The player may have switched while this loaded.
      if (state.selected != code || state.period != period) return;
      emit(state.copyWith(board: () => board, boardLoading: false));
    } on Object catch (error) {
      if (state.selected != code || state.period != period) return;
      emit(
        state.copyWith(
          boardLoading: false,
          error: () => _message(error, 'Couldn’t load the board.'),
        ),
      );
    }
  }

  static String _message(Object error, String fallback) =>
      error is LeagueRepositoryException ? error.message ?? fallback : fallback;
}
