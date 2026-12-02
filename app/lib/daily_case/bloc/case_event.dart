part of 'case_bloc.dart';

sealed class CaseEvent extends Equatable {
  const new();

  @override
  List<Object?> get props => [];
}

/// Load today's case.
final class CaseRequested extends CaseEvent {
  const new();
}

/// Spend a token to reveal one workup card.
final class CardPlayed extends CaseEvent {
  const new(this.type);

  final CardType type;

  @override
  List<Object?> get props => [type];
}

/// Submit a diagnosis. The server decides if it is right.
final class DiagnosisCalled extends CaseEvent {
  const new(this.answer);

  final String answer;

  @override
  List<Object?> get props => [answer];
}
