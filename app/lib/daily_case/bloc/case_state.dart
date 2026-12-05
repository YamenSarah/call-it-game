part of 'case_bloc.dart';

enum CaseStatus { initial, loading, playing, calling, debrief, failure }

/// What the bedside patient shows. Flame reads it; it never drives logic.
enum PatientMood { calm, talking, worried, pain, relieved }

final class CaseState extends Equatable {
  const new({
    this.status = CaseStatus.initial,
    this.caseView,
    this.tokens = 0,
    this.hearts = CaseBloc.startingHearts,
    this.flipped = const [],
    this.mood = PatientMood.calm,
    this.lastVerdict,
    this.calls = const [],
    this.debrief,
    this.earlierNearMisses = 0,
  });

  final CaseStatus status;
  final CaseView? caseView;
  final int tokens;
  final int hearts;

  /// Cards played, in the order the player played them.
  final List<CardType> flipped;
  final PatientMood mood;
  final CallVerdict? lastVerdict;

  /// Every diagnosis called so far, oldest first.
  final List<CallAttempt> calls;
  final Debrief? debrief;

  /// Near misses called before a reload, which [calls] no longer lists.
  final int earlierNearMisses;

  bool isFlipped(CardType type) => flipped.contains(type);

  /// The most recent call, for the feedback line under the findings.
  CallAttempt? get lastCall => calls.isEmpty ? null : calls.last;

  int get heartsLost => CaseBloc.startingHearts - hearts;

  int get nearMisses =>
      earlierNearMisses +
      calls.where((call) => call.verdict == CallVerdict.nearMiss).length;

  CaseState copyWith({
    CaseStatus? status,
    CaseView? caseView,
    int? tokens,
    int? hearts,
    List<CardType>? flipped,
    PatientMood? mood,
    CallVerdict? lastVerdict,
    List<CallAttempt>? calls,
    Debrief? debrief,
  }) => CaseState(
    status: status ?? this.status,
    caseView: caseView ?? this.caseView,
    tokens: tokens ?? this.tokens,
    hearts: hearts ?? this.hearts,
    flipped: flipped ?? this.flipped,
    mood: mood ?? this.mood,
    lastVerdict: lastVerdict ?? this.lastVerdict,
    calls: calls ?? this.calls,
    debrief: debrief ?? this.debrief,
    earlierNearMisses: earlierNearMisses,
  );

  @override
  List<Object?> get props => [
    status,
    caseView,
    tokens,
    hearts,
    flipped,
    mood,
    lastVerdict,
    calls,
    debrief,
    earlierNearMisses,
  ];
}
