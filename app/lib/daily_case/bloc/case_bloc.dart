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
          flipped: progress.flipped,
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

  void _onCardPlayed(CardPlayed event, Emitter<CaseState> emit) {
    if (state.status != CaseStatus.playing) return;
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
