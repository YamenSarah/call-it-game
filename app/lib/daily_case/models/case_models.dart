import 'package:equatable/equatable.dart';

/// The five workup cards, in the fixed order the share grid uses.
enum CardType {
  history,
  exam,
  labs,
  imaging,
  test;

  static CardType fromJson(String value) =>
      CardType.values.firstWhere((type) => type.name == value);
}

/// One face-down workup card. [finding] is shown once the card is played.
class WorkupCard extends Equatable {
  const new({required this.type, required this.label, required this.finding});

  factory fromJson(Map<String, dynamic> json) => WorkupCard(
    type: CardType.fromJson(json['type'] as String),
    label: json['label'] as String,
    finding: json['finding'] as String,
  );

  final CardType type;

  /// Two-word reminder printed on the card face, for example "Chest X-ray".
  final String label;
  final String finding;

  @override
  List<Object?> get props => [type, label, finding];
}

/// A case as the device sees it: never the answer or accepted synonyms.
/// The server checks every call (see shared/case.schema.json).
class CaseView extends Equatable {
  const new({
    required this.id,
    required this.playId,
    required this.chiefComplaint,
    required this.vitals,
    required this.cards,
    this.tokens = 5,
  });

  factory fromJson(Map<String, dynamic> json) => CaseView(
    id: json['id'] as String,
    playId: json['playId'] as String,
    chiefComplaint: json['chiefComplaint'] as String,
    vitals: Map<String, String>.from(json['vitals'] as Map),
    cards: (json['cards'] as List<dynamic>)
        .map((card) => WorkupCard.fromJson(card as Map<String, dynamic>))
        .toList(),
    tokens: json['tokens'] as int? ?? 5,
  );

  final String id;

  /// This player's attempt at the case. Calls are scored against it.
  final String playId;
  final String chiefComplaint;
  final Map<String, String> vitals;
  final List<WorkupCard> cards;
  final int tokens;

  @override
  List<Object?> get props => [
    id,
    playId,
    chiefComplaint,
    vitals,
    cards,
    tokens,
  ];
}

enum CallVerdict {
  correct,
  nearMiss,
  wrong;

  static CallVerdict fromJson(String value) =>
      CallVerdict.values.firstWhere((verdict) => verdict.name == value);
}

/// One diagnosis the player called and how the server judged it.
class CallAttempt extends Equatable {
  const new({required this.answer, required this.verdict});

  final String answer;
  final CallVerdict verdict;

  @override
  List<Object?> get props => [answer, verdict];
}

/// The server's answer to one call.
class CallResult extends Equatable {
  const new({required this.verdict, this.debrief});

  factory fromJson(Map<String, dynamic> json) => CallResult(
    verdict: CallVerdict.fromJson(json['verdict'] as String),
    debrief: json['debrief'] == null
        ? null
        : Debrief.fromJson(json['debrief'] as Map<String, dynamic>),
  );

  final CallVerdict verdict;

  /// Present once the case is over (a correct call, or the last heart lost).
  final Debrief? debrief;

  @override
  List<Object?> get props => [verdict, debrief];
}

class Debrief extends Equatable {
  const new({
    required this.diagnosis,
    required this.pearl,
    required this.author,
    required this.score,
    required this.label,
  });

  factory fromJson(Map<String, dynamic> json) => Debrief(
    diagnosis: json['diagnosis'] as String,
    pearl: json['pearl'] as String,
    author: json['author'] as String,
    score: json['score'] as int,
    label: json['label'] as String,
  );

  final String diagnosis;
  final String pearl;
  final String author;
  final int score;

  /// The server's result label: "Sharp call", "Solid workup", "Got there"
  /// or "Transferred".
  final String label;

  @override
  List<Object?> get props => [diagnosis, pearl, author, score, label];
}
