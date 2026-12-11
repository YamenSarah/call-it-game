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
    this.orders = const [],
    this.ordering = false,
    this.orderFailed = false,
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

  /// Pick mode: items ordered so far, in order, with their results.
  final List<OrderResult> orders;

  /// Pick mode: an order is on its way to the server.
  final bool ordering;

  /// Pick mode: the last order didn't reach the server.
  final bool orderFailed;

  bool get isPick => caseView?.isPick ?? false;

  /// Pick mode: minutes the orders took.
  int get minutesUsed => orders.fold(0, (sum, order) => sum + order.minutes);

  /// Pick mode: minutes left for more orders.
  int get minutesLeft => math.max(0, (caseView?.budget ?? 0) - minutesUsed);

  bool isOrdered(String item) => orders.any((order) => order.item == item);

  /// The orders under one card, in order.
  List<OrderResult> ordersFor(CardType card) =>
      orders.where((order) => order.card == card).toList();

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
    List<OrderResult>? orders,
    bool? ordering,
    bool? orderFailed,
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
    orders: orders ?? this.orders,
    ordering: ordering ?? this.ordering,
    orderFailed: orderFailed ?? this.orderFailed,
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
    orders,
    ordering,
    orderFailed,
  ];
}
