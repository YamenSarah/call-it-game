import 'dart:async';

import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/stats/bloc/stats_cubit.dart';
import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/pixel_icon.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// "Next patient in 7h 12m": the time to the player's local midnight, when
/// the next case opens. At midnight it asks for the new case and fresh
/// stats, so an office left open rolls over by itself. Expects a
/// [CaseBloc] and [StatsCubit] above it.
class NextCaseCountdown extends StatefulWidget {
  const new({this.now, super.key});

  /// The clock; tests pin it.
  final DateTime Function()? now;

  /// "7h 12m", "12m", or null when the case is due.
  static String? remaining(Duration left) {
    if (left <= Duration.zero) return null;
    // Round up, so it never says 0m while a minute is left.
    final minutes = (left.inSeconds + 59) ~/ 60;
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    return hours == 0 ? '${rest}m' : '${hours}h ${rest}m';
  }

  @override
  State<NextCaseCountdown> createState() => _NextCaseCountdownState();
}

class _NextCaseCountdownState extends State<NextCaseCountdown> {
  Timer? _timer;
  bool _rolledOver = false;

  DateTime _now() => (widget.now ?? DateTime.now)();

  Duration _left() {
    final now = _now();
    final midnight = DateTime(now.year, now.month, now.day + 1);
    return midnight.difference(now);
  }

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 20), (_) => _tick());
  }

  void _tick() {
    if (!mounted) return;
    if (_left() <= const Duration(seconds: 1) && !_rolledOver) {
      _rolledOver = true;
      // Give the clock a moment past midnight so the new date is asked for.
      Timer(const Duration(seconds: 2), () {
        if (!mounted) return;
        context.read<CaseBloc>().add(const CaseRequested());
        unawaited(context.read<StatsCubit>().refresh());
      });
    }
    setState(() {});
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = NextCaseCountdown.remaining(_left());
    return Semantics(
      label: left == null
          ? 'The next patient is arriving'
          : 'Next patient in $left',
      excludeSemantics: true,
      child: Row(
        key: const Key('next-case'),
        children: [
          const PixelIcon('clock', scale: 1),
          const SizedBox(width: Space.s),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: left == null
                      ? 'Next patient arriving…'
                      : 'Next patient in ',
                ),
                if (left != null)
                  TextSpan(text: left, style: GameText.numberSmall.onPaper),
              ],
            ),
            style: GameText.body.onPaperSoft,
          ),
        ],
      ),
    );
  }
}
