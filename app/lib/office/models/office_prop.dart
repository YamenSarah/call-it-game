/// The things in the office the player can tap (GDD, visual direction):
/// the case file opens today's case, the rest lead to later features.
enum OfficeProp {
  /// Filing cabinet with case folders: today's case.
  caseFile(label: "Today's case", standCol: 1, standRow: 1),

  /// Cork board with the rankings: leagues.
  board(label: 'League board', standCol: 1, standRow: 6),

  /// Locker: your stats.
  locker(label: 'Locker', standCol: 4, standRow: 1),

  /// Old PC on the desk: settings.
  computer(label: 'Computer', standCol: 2, standRow: 5),

  /// Door: live case races.
  door(label: 'Door', standCol: 6, standRow: 1);

  new({required this.label, required this.standCol, required this.standRow});

  /// Short name for semantics and "coming soon" messages.
  final String label;

  /// The tile the intern walks to before the prop opens.
  final int standCol;
  final int standRow;
}
