import 'package:app/career/models/career.dart';
import 'package:app/career/models/locker.dart';
import 'package:equatable/equatable.dart';

/// The player's lifetime numbers and shift streak, as the server counts
/// them (`GET /api/me/stats`).
class PlayerStats extends Equatable {
  const new({
    this.played = 0,
    this.solved = 0,
    this.solveRate = 0,
    this.averageScore = 0,
    this.labels = const {},
    this.currentStreak = 0,
    this.bestStreak = 0,
    this.callOutAvailable = false,
    this.career = const Career(),
    this.locker = const Locker(),
  });

  factory fromJson(Map<String, dynamic> json) {
    final streak = json['streak'] as Map<String, dynamic>? ?? const {};
    return PlayerStats(
      played: json['played'] as int? ?? 0,
      solved: json['solved'] as int? ?? 0,
      solveRate: json['solveRate'] as int? ?? 0,
      averageScore: json['averageScore'] as int? ?? 0,
      labels: Map<String, int>.from(json['labels'] as Map? ?? const {}),
      currentStreak: streak['current'] as int? ?? 0,
      bestStreak: streak['best'] as int? ?? 0,
      callOutAvailable: streak['callOutAvailable'] as bool? ?? false,
      career: json['career'] == null
          ? const Career()
          : Career.fromJson(json['career'] as Map<String, dynamic>),
      locker: json['locker'] == null
          ? const Locker()
          : Locker.fromJson(json['locker'] as Map<String, dynamic>),
    );
  }

  final int played;
  final int solved;

  /// Whole percent of played cases solved.
  final int solveRate;
  final int averageScore;

  /// Finished cases by result label ("Sharp call", "Transferred", ...).
  final Map<String, int> labels;

  /// Days in a row with a finished case.
  final int currentStreak;
  final int bestStreak;

  /// Whether this week's free call-out is still unused.
  final bool callOutAvailable;

  /// XP and rank.
  final Career career;

  /// Specialty stamps and achievements.
  final Locker locker;

  @override
  List<Object?> get props => [
    played,
    solved,
    solveRate,
    averageScore,
    labels,
    currentStreak,
    bestStreak,
    callOutAvailable,
    career,
    locker,
  ];
}
