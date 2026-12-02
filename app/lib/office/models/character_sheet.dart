import 'dart:ui';

/// The layout of one character's sprite sheet, read from the JSON that
/// `tool/office/characters.py` writes next to the image. Every frame is one
/// [cell]; each row of the sheet is one animation in one direction.
class CharacterSheet {
  const new({
    required this.cell,
    required this.feet,
    required this.headTop,
    required this.animations,
  });

  factory fromJson(Map<String, dynamic> json) {
    final cell = json['cell'] as List<dynamic>;
    final feet = json['feet'] as List<dynamic>;
    final animations = json['animations'] as Map<String, dynamic>;
    return CharacterSheet(
      cell: Size((cell[0] as num).toDouble(), (cell[1] as num).toDouble()),
      feet: Offset((feet[0] as num).toDouble(), (feet[1] as num).toDouble()),
      headTop: (json['head'] as num).toDouble(),
      animations: {
        for (final entry in animations.entries)
          entry.key: SheetAnimation.fromJson(
            entry.value as Map<String, dynamic>,
          ),
      },
    );
  }

  /// The size of one frame.
  final Size cell;

  /// Where the character stands inside a frame.
  final Offset feet;

  /// The row of a frame where the standing character's head starts.
  final double headTop;

  /// By pose name ("idle", "walk", ...).
  final Map<String, SheetAnimation> animations;
}

class SheetAnimation {
  const new({required this.frames, required this.fps, required this.rows});

  factory fromJson(Map<String, dynamic> json) => SheetAnimation(
    frames: json['frames'] as int,
    fps: (json['fps'] as num).toDouble(),
    rows: Map<String, int>.from(json['rows'] as Map),
  );

  final int frames;
  final double fps;

  /// The sheet row for each direction name ("south-east", ...). A pose
  /// need not have every direction.
  final Map<String, int> rows;
}
