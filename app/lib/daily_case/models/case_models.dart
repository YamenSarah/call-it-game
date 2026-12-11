import 'package:app/career/models/career.dart';
import 'package:app/career/models/locker.dart';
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

  /// Null for a name this app doesn't know.
  static CardType? tryParse(String value) {
    for (final type in values) {
      if (type.name == value) return type;
    }
    return null;
  }
}

/// Which rules today's case plays by (GDD "Case variants").
enum CaseVariant {
  daily,

  /// A rare diagnosis on a Friday: 3 tokens, score x1.5.
  zebraFriday;

  static CaseVariant fromJson(String? value) =>
      value == 'zebraFriday' ? zebraFriday : daily;
}

/// How the workup plays: flip a card per type and read it, or order items
/// from the shared menu card by card, each costing minutes.
enum CaseMode {
  flip,
  pick;

  static CaseMode fromJson(String? value) => value == 'pick' ? pick : flip;
}

/// One face-down workup card. In flip mode [finding] is shown once the card
/// is played; in pick mode it is empty and the card opens its order sheet.
class WorkupCard extends Equatable {
  const new({required this.type, required this.label, this.finding = ''});

  factory fromJson(Map<String, dynamic> json) => WorkupCard(
    type: CardType.fromJson(json['type'] as String),
    label: json['label'] as String,
    finding: json['finding'] as String? ?? '',
  );

  final CardType type;

  /// Two-word reminder printed on the card face, for example "Chest X-ray".
  final String label;
  final String finding;

  @override
  List<Object?> get props => [type, label, finding];
}

/// Something a player can order in a pick-mode case: a question, an exam,
/// a lab, a scan or a bedside test. The menu is the same for every case.
class MenuItem extends Equatable {
  const new({
    required this.id,
    required this.card,
    required this.label,
    required this.minutes,
  });

  factory fromJson(Map<String, dynamic> json) => MenuItem(
    id: json['id'] as String,
    card: CardType.fromJson(json['card'] as String),
    label: json['label'] as String,
    minutes: json['minutes'] as int,
  );

  /// `<card>.<name>`, for example `labs.cbc`.
  final String id;
  final CardType card;
  final String label;
  final int minutes;

  @override
  List<Object?> get props => [id, card, label, minutes];
}

/// An ordered item and what it showed.
class OrderResult extends Equatable {
  const new({
    required this.item,
    required this.card,
    required this.label,
    required this.minutes,
    required this.result,
  });

  factory fromJson(Map<String, dynamic> json) => OrderResult(
    item: json['item'] as String,
    card: CardType.fromJson(json['card'] as String),
    label: json['label'] as String,
    minutes: json['minutes'] as int,
    result: json['result'] as String,
  );

  final String item;
  final CardType card;
  final String label;
  final int minutes;
  final String result;

  @override
  List<Object?> get props => [item, card, label, minutes, result];
}

/// The server's answer to an order: every order so far and the minutes
/// they took.
class OrderUpdate extends Equatable {
  const new({required this.orders, required this.minutes});

  factory fromJson(Map<String, dynamic> json) => OrderUpdate(
    orders: [
      for (final order in json['orders'] as List<dynamic>)
        OrderResult.fromJson(order as Map<String, dynamic>),
    ],
    minutes: json['minutes'] as int,
  );

  final List<OrderResult> orders;
  final int minutes;

  @override
  List<Object?> get props => [orders, minutes];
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
    this.patient,
    this.symptoms = const [],
    this.progress,
    this.variant = CaseVariant.daily,
    this.mode = CaseMode.flip,
    this.budget = 0,
    this.menu = const [],
  });

  factory fromJson(Map<String, dynamic> json) => CaseView(
    variant: CaseVariant.fromJson(json['variant'] as String?),
    mode: CaseMode.fromJson(json['mode'] as String?),
    budget: json['budget'] as int? ?? 0,
    menu: [
      for (final item in json['menu'] as List<dynamic>? ?? const [])
        MenuItem.fromJson(item as Map<String, dynamic>),
    ],
    progress: json['progress'] == null
        ? null
        : CaseProgress.fromJson(json['progress'] as Map<String, dynamic>),
    id: json['id'] as String,
    playId: json['playId'] as String,
    chiefComplaint: json['chiefComplaint'] as String,
    vitals: Map<String, String>.from(json['vitals'] as Map),
    cards: (json['cards'] as List<dynamic>)
        .map((card) => WorkupCard.fromJson(card as Map<String, dynamic>))
        .toList(),
    tokens: json['tokens'] as int? ?? 5,
    patient: json['patient'] as String?,
    symptoms: [
      for (final name in json['symptoms'] as List<dynamic>? ?? const [])
        ?SymptomIcon.tryParse(name as String),
    ],
  );

  final String id;

  /// This player's attempt at the case. Calls are scored against it.
  final String playId;
  final String chiefComplaint;
  final Map<String, String> vitals;
  final List<WorkupCard> cards;
  final int tokens;

  /// Which bedside patient sprite to show (see `PatientLook`). Optional:
  /// without it the look is picked from the case id.
  final String? patient;

  /// Icon bubbles over the patient. Symptoms are shown this way, never on
  /// the patient's face or body (art/STYLE.md).
  final List<SymptomIcon> symptoms;

  /// Where this player already is in the case, saved by the server, so a
  /// reload picks up instead of starting over. Null for a fresh play.
  final CaseProgress? progress;

  /// Zebra Friday or a plain daily case. The server applies its rules; the
  /// app only says so.
  final CaseVariant variant;

  bool get isZebraFriday => variant == CaseVariant.zebraFriday;

  /// Flip a card, or order from the menu.
  final CaseMode mode;

  bool get isPick => mode == CaseMode.pick;

  /// Pick mode: minutes the workup may take.
  final int budget;

  /// Pick mode: everything that can be ordered, in menu order.
  final List<MenuItem> menu;

  /// The menu items under one card.
  List<MenuItem> menuFor(CardType card) =>
      menu.where((item) => item.card == card).toList();

  @override
  List<Object?> get props => [
    mode,
    budget,
    menu,
    id,
    playId,
    chiefComplaint,
    vitals,
    cards,
    tokens,
    patient,
    symptoms,
    progress,
    variant,
  ];
}

/// The server's record of a play so far.
class CaseProgress extends Equatable {
  const new({
    this.flipped = const [],
    this.orders = const [],
    this.wrong = 0,
    this.nearMisses = 0,
    this.debrief,
  });

  factory fromJson(Map<String, dynamic> json) => CaseProgress(
    orders: [
      for (final order in json['orders'] as List<dynamic>? ?? const [])
        OrderResult.fromJson(order as Map<String, dynamic>),
    ],
    flipped: [
      for (final name in json['flipped'] as List<dynamic>? ?? const [])
        ?CardType.tryParse(name as String),
    ],
    wrong: json['wrong'] as int? ?? 0,
    nearMisses: json['nearMisses'] as int? ?? 0,
    debrief: json['debrief'] == null
        ? null
        : Debrief.fromJson(json['debrief'] as Map<String, dynamic>),
  );

  /// Cards flipped, in order.
  final List<CardType> flipped;

  /// Pick mode: items ordered, in order, with their results.
  final List<OrderResult> orders;
  final int wrong;
  final int nearMisses;

  /// Present once the case is over.
  final Debrief? debrief;

  @override
  List<Object?> get props => [flipped, orders, wrong, nearMisses, debrief];
}

/// Symptom bubbles the bedside can show. The name is the JSON value and the
/// icon file in `assets/images/icons/`.
enum SymptomIcon {
  heart,
  lungs,
  stomach,
  fever,
  brain,
  headache,
  blood,
  bone,
  eye,
  kidney,
  dizzy,
  rash,
  throat,
  pill;

  /// Unknown names are dropped so a newer server never breaks an older app.
  static SymptomIcon? tryParse(String value) {
    for (final icon in values) {
      if (icon.name == value) return icon;
    }
    return null;
  }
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
    this.solved,
    this.luckyGuess = false,
    this.decidingChecks = const [],
    this.notRuledOut = const [],
    this.notNeeded = const [],
    this.minutes,
    this.xpGained = 0,
    this.career,
    this.rankUp = false,
    this.locker,
  });

  factory fromJson(Map<String, dynamic> json) => Debrief(
    diagnosis: json['diagnosis'] as String,
    pearl: json['pearl'] as String,
    author: json['author'] as String,
    score: json['score'] as int,
    label: json['label'] as String,
    solved: json['solved'] as bool?,
    luckyGuess: json['luckyGuess'] as bool? ?? false,
    decidingChecks: [
      for (final check in json['decidingChecks'] as List? ?? const [])
        (check as Map<String, dynamic>)['label'] as String,
    ],
    notRuledOut: [
      for (final name in json['notRuledOut'] as List? ?? const [])
        name as String,
    ],
    notNeeded: [
      for (final name in json['notNeeded'] as List? ?? const []) name as String,
    ],
    minutes: json['minutes'] as int?,
    xpGained: json['xpGained'] as int? ?? 0,
    career: json['career'] == null
        ? null
        : Career.fromJson(json['career'] as Map<String, dynamic>),
    rankUp: json['rankUp'] as bool? ?? false,
    locker: json['locker'] == null
        ? null
        : LockerGain.fromJson(json['locker'] as Map<String, dynamic>),
  );

  final String diagnosis;
  final String pearl;
  final String author;
  final int score;

  /// The server's result label: "Sharp call", "Solid workup", "Got there",
  /// "Lucky guess" or "Transferred".
  final String label;

  /// Whether the right diagnosis was called; null from an older server.
  final bool? solved;

  /// Called right before any deciding check was flipped: half points.
  final bool luckyGuess;

  /// Labels of the cards that settle the case ("ECG"), any one of which
  /// confirms it. Empty from an older server.
  final List<String> decidingChecks;

  /// Pick mode: what else it could have been that the workup didn't rule
  /// out.
  final List<String> notRuledOut;

  /// Pick mode: orders this case didn't need.
  final List<String> notNeeded;

  /// Pick mode: minutes the workup took. Null in flip mode.
  final int? minutes;

  /// XP this case added (its score).
  final int xpGained;

  /// XP and rank right after this case; null from an older server.
  final Career? career;

  /// Whether this case moved the player up a rank.
  final bool rankUp;

  /// The stamp and achievements this case earned; null from an older
  /// server.
  final LockerGain? locker;

  @override
  List<Object?> get props => [
    diagnosis,
    pearl,
    author,
    score,
    label,
    solved,
    luckyGuess,
    decidingChecks,
    notRuledOut,
    notNeeded,
    minutes,
    xpGained,
    career,
    rankUp,
    locker,
  ];
}
