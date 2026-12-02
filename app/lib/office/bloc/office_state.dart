part of 'office_cubit.dart';

enum OfficePhase {
  /// The player has not been in the office yet this session.
  closed,

  /// The opening scene is playing.
  intro,

  /// The scene is over; the intern potters about.
  idle,
}

final class OfficeState extends Equatable {
  const new({
    required this.scenario,
    this.phase = OfficePhase.closed,
    this.run = 0,
    this.reducedMotion = false,
  });

  final OfficePhase phase;

  /// The opening scene for this visit.
  final IntroScenario scenario;

  /// Goes up each time a scene starts, so replaying the same scene is a
  /// new state.
  final int run;

  /// No scenes and no wandering: the intern stands still.
  final bool reducedMotion;

  OfficeState copyWith({
    OfficePhase? phase,
    IntroScenario? scenario,
    int? run,
    bool? reducedMotion,
  }) => OfficeState(
    phase: phase ?? this.phase,
    scenario: scenario ?? this.scenario,
    run: run ?? this.run,
    reducedMotion: reducedMotion ?? this.reducedMotion,
  );

  @override
  List<Object?> get props => [phase, scenario, run, reducedMotion];
}
