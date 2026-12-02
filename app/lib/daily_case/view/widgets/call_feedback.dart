import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/models/case_models.dart';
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
    final colors = Theme.of(context).colorScheme;
    final nearMiss = state.lastCall!.verdict == CallVerdict.nearMiss;
    final background = nearMiss
        ? colors.tertiaryContainer
        : colors.errorContainer;
    final foreground = nearMiss
        ? colors.onTertiaryContainer
        : colors.onErrorContainer;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Semantics(
        liveRegion: true,
        child: DecoratedBox(
          key: Key('call-feedback-${state.lastCall!.verdict.name}'),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: foreground),
            ),
          ),
        ),
      ),
    );
  }
}
