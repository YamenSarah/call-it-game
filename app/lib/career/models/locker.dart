import 'package:equatable/equatable.dart';

/// One specialty on the stamp card.
class Stamp extends Equatable {
  const new({required this.id, required this.name, this.earned = false});

  factory fromJson(Map<String, dynamic> json) => Stamp(
    id: json['id'] as String,
    name: json['name'] as String,
    earned: json['earned'] as bool? ?? false,
  );

  final String id;
  final String name;

  /// A case of this specialty solved.
  final bool earned;

  @override
  List<Object?> get props => [id, name, earned];
}

/// One achievement and how close the player is.
class Achievement extends Equatable {
  const new({
    required this.id,
    required this.name,
    required this.goal,
    required this.target,
    this.progress = 0,
    this.earned = false,
  });

  factory fromJson(Map<String, dynamic> json) => Achievement(
    id: json['id'] as String,
    name: json['name'] as String,
    goal: json['goal'] as String,
    target: json['target'] as int,
    progress: json['progress'] as int? ?? 0,
    earned: json['earned'] as bool? ?? false,
  );

  final String id;
  final String name;

  /// What earns it, for the player ("Reach a 7-shift streak").
  final String goal;
  final int target;
  final int progress;
  final bool earned;

  @override
  List<Object?> get props => [id, name, goal, target, progress, earned];
}

/// The stamp card and achievements, as the server counts them.
class Locker extends Equatable {
  const new({this.stamps = const [], this.achievements = const []});

  factory fromJson(Map<String, dynamic> json) => Locker(
    stamps: [
      for (final stamp in json['stamps'] as List? ?? const [])
        Stamp.fromJson(stamp as Map<String, dynamic>),
    ],
    achievements: [
      for (final achievement in json['achievements'] as List? ?? const [])
        Achievement.fromJson(achievement as Map<String, dynamic>),
    ],
  );

  final List<Stamp> stamps;
  final List<Achievement> achievements;

  int get stampsEarned => stamps.where((stamp) => stamp.earned).length;
  int get achievementsEarned => achievements.where((a) => a.earned).length;

  @override
  List<Object?> get props => [stamps, achievements];
}

/// What one case added to the locker, on its debrief.
class LockerGain extends Equatable {
  const new({
    required this.stamp,
    this.newStamp = false,
    this.unlocked = const [],
  });

  factory fromJson(Map<String, dynamic> json) {
    final stamp = json['stamp'] as Map<String, dynamic>;
    return LockerGain(
      stamp: Stamp(id: stamp['id'] as String, name: stamp['name'] as String),
      newStamp: stamp['isNew'] as bool? ?? false,
      unlocked: [
        for (final achievement in json['unlocked'] as List? ?? const [])
          (achievement as Map<String, dynamic>)['name'] as String,
      ],
    );
  }

  /// The stamp this case counts for.
  final Stamp stamp;

  /// Whether this case earned [stamp] for the first time.
  final bool newStamp;

  /// Names of achievements this case earned.
  final List<String> unlocked;

  bool get isEmpty => !newStamp && unlocked.isEmpty;

  @override
  List<Object?> get props => [stamp, newStamp, unlocked];
}
