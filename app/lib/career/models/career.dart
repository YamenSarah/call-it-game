import 'package:equatable/equatable.dart';

/// One step of the career ladder, as the server sends it.
class Rank extends Equatable {
  const new({
    required this.id,
    required this.name,
    required this.xp,
    required this.office,
  });

  factory fromJson(Map<String, dynamic> json) => Rank(
    id: json['id'] as String,
    name: json['name'] as String,
    xp: json['xp'] as int,
    office: json['office'] as String,
  );

  /// Where every player starts, before the server says otherwise.
  static const Rank first = Rank(
    id: 'ms3',
    name: 'MS3',
    xp: 0,
    office: 'Student workroom',
  );

  final String id;
  final String name;

  /// XP needed to reach this rank.
  final int xp;

  /// The room this rank works from.
  final String office;

  @override
  List<Object?> get props => [id, name, xp, office];
}

/// The player's XP and rank. The server counts XP (every finished case adds
/// its score) and picks the rank; the app only shows them.
class Career extends Equatable {
  const new({this.xp = 0, this.rank = Rank.first, this.next});

  factory fromJson(Map<String, dynamic> json) => Career(
    xp: json['xp'] as int? ?? 0,
    rank: json['rank'] == null
        ? Rank.first
        : Rank.fromJson(json['rank'] as Map<String, dynamic>),
    next: json['next'] == null
        ? null
        : Rank.fromJson(json['next'] as Map<String, dynamic>),
  );

  final int xp;
  final Rank rank;

  /// The next rank up; null at the top of the ladder.
  final Rank? next;

  /// XP still needed for [next]; 0 at the top.
  int get xpToNext => next == null ? 0 : next!.xp - xp;

  /// How far through this rank, 0 to 1. Full at the top of the ladder.
  double get progress {
    final next = this.next;
    if (next == null) return 1;
    final span = next.xp - rank.xp;
    return span <= 0 ? 1 : ((xp - rank.xp) / span).clamp(0, 1).toDouble();
  }

  @override
  List<Object?> get props => [xp, rank, next];
}
