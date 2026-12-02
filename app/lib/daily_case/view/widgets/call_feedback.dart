import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/models/case_models.dart';
import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/pixel_box.dart';
import 'package:app/ui/widgets/pixel_icon.dart';
import 'package:material_ui/material_ui.dart';

/// One line under the findings that says how the last call went: a near
/// miss asks for more specificity (no heart lost), a wrong call says a heart
/// was lost and how many are left (GDD "Calls").
class CallFeedback extends StatelessWidget {
  const new({required this.state, super.key});

  final CaseState state;

  static String? message(CaseState state) {
    final call = state.lastCall;
    if (call == null) return null;
    return switch (call.verdict) {
      CallVerdict.correct => null,
      CallVerdict.nearMiss => '“${call.answer}” is close. Be more specific.',
      CallVerdict.wrong =>
        '“${call.answer}” isn’t it. You lost a heart, '
            '${state.hearts} ${state.hearts == 1 ? 'heart' : 'hearts'} left.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final text = message(state);
    if (text == null) return const SizedBox.shrink();
    final nearMiss = state.lastCall!.verdict == CallVerdict.nearMiss;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.m, Space.xs, Space.m, 0),
      child: Semantics(
        liveRegion: true,
        child: PixelPanel(
          key: Key('call-feedback-${state.lastCall!.verdict.name}'),
          style: nearMiss ? PixelBoxStyle.warning : PixelBoxStyle.danger,
          padding: const EdgeInsets.symmetric(
            horizontal: Space.s,
            vertical: Space.xs,
          ),
          child: Row(
            children: [
              PixelIcon(nearMiss ? 'search' : 'cross', scale: 1),
              const SizedBox(width: Space.s),
              Expanded(
                child: Text(
                  text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GameText.bodySmall.onPaper,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
