import 'package:equatable/equatable.dart';

/// Which stretch of days a board adds up.
enum LeaguePeriod {
  day('Today'),
  week('This week'),
  all('All time');

  new(this.label);

  /// What the board's tab says.
  final String label;
}

/// A league as an invite link shows it, before joining.
class LeagueInvite extends Equatable {
  const new({required this.code, required this.name, required this.members});

  factory fromJson(Map<String, dynamic> json) => LeagueInvite(
    code: json['code'] as String,
    name: json['name'] as String,
    members: json['members'] as int? ?? 0,
  );

  /// The invite code, the league's handle in links and the API.
  final String code;
  final String name;
  final int members;

  @override
  List<Object?> get props => [code, name, members];
}

/// One of the player's leagues.
class League extends LeagueInvite {
  const new({
    required super.code,
    required super.name,
    required super.members,
    required this.you,
  });

  factory fromJson(Map<String, dynamic> json) => League(
    code: json['code'] as String,
    name: json['name'] as String,
    members: json['members'] as int? ?? 0,
    you: json['you'] as String? ?? '',
  );

  /// The name the player goes by in this league.
  final String you;

  @override
  List<Object?> get props => [...super.props, you];
}

/// One member's line on a board, as the server ranks it.
class BoardRow extends Equatable {
  const new({
    required this.rank,
    required this.name,
    required this.score,
    required this.played,
    required this.solved,
    this.you = false,
  });

  factory fromJson(Map<String, dynamic> json) => BoardRow(
    rank: json['rank'] as int,
    name: json['name'] as String,
    score: json['score'] as int? ?? 0,
    played: json['played'] as int? ?? 0,
    solved: json['solved'] as int? ?? 0,
    you: json['you'] as bool? ?? false,
  );

  final int rank;
  final String name;
  final int score;
  final int played;
  final int solved;

  /// This row is the player.
  final bool you;

  @override
  List<Object?> get props => [rank, name, score, played, solved, you];
}

/// A league's standings for one period.
class LeagueBoard extends Equatable {
  const new({required this.code, required this.period, required this.rows});

  factory fromJson(Map<String, dynamic> json) => LeagueBoard(
    code: (json['league'] as Map<String, dynamic>)['code'] as String,
    period: LeaguePeriod.values.byName(json['period'] as String),
    rows: [
      for (final row in json['rows'] as List<dynamic>)
        BoardRow.fromJson(row as Map<String, dynamic>),
    ],
  );

  final String code;
  final LeaguePeriod period;
  final List<BoardRow> rows;

  @override
  List<Object?> get props => [code, period, rows];
}
