import 'package:app/app/brand.dart';
import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/models/case_models.dart';

/// The Wordle-style text grid a player pastes into a group chat (GDD
/// "Sharing"): one square per workup card in the fixed [CardType] order,
/// orange if flipped (or, in pick mode, if anything was ordered from it)
/// and dark if skipped, the workup minutes in pick mode, then hearts left,
/// score and result label. It never names the diagnosis or what was
/// ordered.
abstract final class ShareGrid {
  static const String flippedSquare = '🟧';
  static const String skippedSquare = '⬛';
  static const String heartLeft = '❤️';
  static const String heartLost = '🤍';
  static const String zebra = '🦓';

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// The card row, for example `🟧⬛⬛⬛🟧`.
  static String cards(List<CardType> flipped) => CardType.values
      .map((type) => flipped.contains(type) ? flippedSquare : skippedSquare)
      .join();

  /// The hearts row, for example `❤️❤️🤍`.
  static String hearts(int left) {
    final kept = left.clamp(0, CaseBloc.startingHearts);
    return heartLeft * kept + heartLost * (CaseBloc.startingHearts - kept);
  }

  /// The grid without the header: what the debrief previews.
  static String grid(CaseState state, Debrief debrief) =>
      '${cards(state.flipped)}'
      '${debrief.minutes != null ? ' · ${debrief.minutes} min' : ''}\n'
      '${hearts(state.hearts)} ${debrief.score} · ${debrief.label}';

  /// The full text copied to the clipboard. [date] is the player's local
  /// date of the case. A Zebra Friday says so in the header.
  static String text(CaseState state, Debrief debrief, DateTime date) {
    final zebraFriday = state.caseView?.isZebraFriday ?? false;
    return '$kGameName · ${_months[date.month - 1]} ${date.day}, '
        '${date.year}${zebraFriday ? ' · $zebra Zebra Friday' : ''}\n'
        '${grid(state, debrief)}';
  }
}
