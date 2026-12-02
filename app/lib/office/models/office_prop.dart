import 'dart:ui';

/// The things in the office the player can tap (GDD, visual direction):
/// the case file opens today's case, the rest lead to later features.
///
/// Hit boxes and stand points are in office art pixels on the 384x416
/// `intern_office.png`. If the room art changes, re-measure them.
enum OfficeProp {
  /// Filing cabinet with case folders: today's case.
  caseFile(
    label: "Today's case",
    hitBox: Rect.fromLTWH(125, 140, 66, 68),
    standPoint: Offset(196, 238),
  ),

  /// Cork board: leagues and rankings.
  board(
    label: 'League board',
    hitBox: Rect.fromLTWH(80, 70, 73, 70),
    standPoint: Offset(168, 252),
  ),

  /// Locker: your stats.
  locker(
    label: 'Locker',
    hitBox: Rect.fromLTWH(191, 65, 28, 147),
    standPoint: Offset(222, 236),
  ),

  /// Old PC on the desk: settings.
  computer(
    label: 'Computer',
    hitBox: Rect.fromLTWH(56, 172, 49, 50),
    standPoint: Offset(168, 262),
  ),

  /// Door: live case races.
  door(
    label: 'Door',
    hitBox: Rect.fromLTWH(284, 100, 56, 145),
    standPoint: Offset(296, 268),
  );

  new({required this.label, required this.hitBox, required this.standPoint});

  /// Short name for semantics and "coming soon" messages.
  final String label;

  /// The tappable area.
  final Rect hitBox;

  /// Where the intern's feet go before the prop opens.
  final Offset standPoint;
}
