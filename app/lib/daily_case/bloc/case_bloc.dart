import 'dart:async';
import 'dart:math' as math;

import 'package:app/daily_case/data/case_repository.dart';
import 'package:app/daily_case/models/case_models.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'case_event.dart';
part 'case_state.dart';

/// Owns one play of the daily case. Flutter widgets (card hand, findings,
/// call box) and Flame components (the bedside patient) both read this bloc;
/// only events change it. See docs/architecture/flutter-flame-bloc.md.
class CaseBloc extends Bloc<CaseEvent, CaseState> {
  new({required this._repository}) : super(const CaseState()) {
    on<CaseRequested>(_onRequested);
    on<CardPlayed>(_onCardPlayed);
    on<DiagnosisCalled>(_onDiagnosisCalled);
    on<ItemsOrdered>(_onItemsOrdered);
  }

  static const int startingHearts = 3;

  /// Wait before retrying a flip the server didn't take; grows each try.
  static Duration flipRetryDelay = const Duration(milliseconds: 500);

  final CaseRepository _repository;

  Future<void> _onRequested(
    CaseRequested event,
    Emitter<CaseState> emit,
  ) async {
    emit(state.copyWith(status: CaseStatus.loading));
    try {
      final caseView = await _repository.fetchToday();
      // Pick up where the server says this player is: cards already
      // flipped stay flipped, lost hearts stay lost, a finished case opens
      // on its debrief.
      final progress = caseView.progress ?? const CaseProgress();
      final debrief = progress.debrief;
      emit(
        CaseState(
          status: debrief != null ? CaseStatus.debrief : CaseStatus.playing,
          caseView: caseView,
          tokens: math.max(0, caseView.tokens - progress.flipped.length),
          flipped: caseView.isPick
              ? cardsOf(progress.orders)
              : progress.flipped,
          orders: progress.orders,
          hearts: math.max(0, startingHearts - progress.wrong),
          earlierNearMisses: progress.nearMisses,
          debrief: debrief,
          mood: switch (debrief) {
            null => PatientMood.calm,
            Debrief(solved: true) => PatientMood.relieved,
            Debrief(solved: false) => PatientMood.worried,
            Debrief(label: 'Transferred') => PatientMood.worried,
            _ => PatientMood.relieved,
          },
        ),
      );
    } on Exception {
      emit(state.copyWith(status: CaseStatus.failure));
    }
  }

  /// The cards with at least one order, in the order first used: what the
  /// share grid shows as played in pick mode.
  static List<CardType> cardsOf(List<OrderResult> orders) =>
      <CardType>{for (final order in orders) order.card}.toList();

  Future<void> _onItemsOrdered(
    ItemsOrdered event,
    Emitter<CaseState> emit,
  ) async {
    final caseView = state.caseView;
    if (state.status != CaseStatus.playing || caseView == null) return;
    if (!caseView.isPick || state.ordering) return;
    final fresh = event.items.where((id) => !state.isOrdered(id)).toList();
    final prices = {for (final item in caseView.menu) item.id: item.minutes};
    if (fresh.any((id) => !prices.containsKey(id))) return;
    final minutes = fresh.fold<int>(0, (sum, id) => sum + prices[id]!);
    // The server refuses an order past the budget; don't send one.
    if (fresh.isEmpty || minutes > state.minutesLeft) return;
    emit(state.copyWith(ordering: true, orderFailed: false));
    try {
      final update = await _repository.order(
        playId: caseView.playId,
        items: fresh,
      );
      // A call that ended the case while this was on its way wins.
      if (state.status != CaseStatus.playing) {
        emit(state.copyWith(ordering: false));
        return;
      }
      emit(
        state.copyWith(
          ordering: false,
          orders: update.orders,
          flipped: cardsOf(update.orders),
          mood: PatientMood.talking,
        ),
      );
    } on Exception {
      emit(state.copyWith(ordering: false, orderFailed: true));
    }
  }

  void _onCardPlayed(CardPlayed event, Emitter<CaseState> emit) {
    if (state.status != CaseStatus.playing) return;
    if (state.isPick) return;
    if (state.tokens == 0 || state.flipped.contains(event.type)) return;
    emit(
      state.copyWith(
        tokens: state.tokens - 1,
        flipped: [...state.flipped, event.type],
        mood: PatientMood.talking,
      ),
    );
    final playId = state.caseView?.playId;
    if (playId == null) return;
    // Recorded in the background, with a couple of retries. If it still
    // fails, the call sends every flipped card, so the score is right.
    unawaited(_recordFlip(playId, event.type));
  }

  Future<void> _recordFlip(String playId, CardType card) async {
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        await _repository.flip(playId: playId, card: card);
        return;
      } on Object {
        await Future<void>.delayed(flipRetryDelay * (attempt + 1));
      }
    }
  }

  Future<void> _onDiagnosisCalled(
    DiagnosisCalled event,
    Emitter<CaseState> emit,
  ) async {
    final caseView = state.caseView;
    if (state.status != CaseStatus.playing || caseView == null) return;
    emit(state.copyWith(status: CaseStatus.calling));
    try {
      final result = await _repository.call(
        playId: caseView.playId,
        answer: event.answer,
        flipped: state.flipped,
        orders: [for (final order in state.orders) order.item],
      );
      emit(_applyResult(event.answer, result));
    } on Exception {
      emit(state.copyWith(status: CaseStatus.playing));
    }
  }

  CaseState _applyResult(String answer, CallResult result) {
    final hearts = result.verdict == CallVerdict.wrong
        ? state.hearts - 1
        : state.hearts;
    final over = result.debrief != null || hearts == 0;
    return state.copyWith(
      status: over ? CaseStatus.debrief : CaseStatus.playing,
      hearts: hearts,
      lastVerdict: result.verdict,
      calls: [
        ...state.calls,
        CallAttempt(answer: answer, verdict: result.verdict),
      ],
      debrief: result.debrief,
      mood: switch (result.verdict) {
        CallVerdict.correct => PatientMood.relieved,
        CallVerdict.nearMiss => PatientMood.worried,
        CallVerdict.wrong => PatientMood.worried,
      },
    );
  }
}
