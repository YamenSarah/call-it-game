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
    this.debrief,
  });

  final CaseStatus status;
  final CaseView? caseView;
  final int tokens;
  final int hearts;

  /// Cards played, in the order the player played them.
  final List<CardType> flipped;
  final PatientMood mood;
  final CallVerdict? lastVerdict;
  final Debrief? debrief;

  bool isFlipped(CardType type) => flipped.contains(type);

  CaseState copyWith({
    CaseStatus? status,
    CaseView? caseView,
    int? tokens,
    int? hearts,
    List<CardType>? flipped,
    PatientMood? mood,
    CallVerdict? lastVerdict,
    Debrief? debrief,
  }) => CaseState(
    status: status ?? this.status,
    caseView: caseView ?? this.caseView,
    tokens: tokens ?? this.tokens,
    hearts: hearts ?? this.hearts,
    flipped: flipped ?? this.flipped,
    mood: mood ?? this.mood,
    lastVerdict: lastVerdict ?? this.lastVerdict,
    debrief: debrief ?? this.debrief,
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
    debrief,
  ];
}
