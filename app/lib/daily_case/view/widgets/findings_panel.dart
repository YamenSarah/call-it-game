import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Vitals, then each played card's finding in the order played.
/// Clinical text is real text, never pixel font (GDD "Phone first").
class FindingsPanel extends StatelessWidget {
  const new({required this.state, super.key});

  final CaseState state;

  @override
  Widget build(BuildContext context) {
    final caseView = state.caseView!;
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 4,
          children: [
            for (final entry in caseView.vitals.entries)
              Text('${entry.key} ${entry.value}', style: textTheme.bodySmall),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Tokens ${state.tokens} · Hearts ${state.hearts}',
          key: const Key('status-line'),
          style: textTheme.labelMedium,
        ),
        for (final type in state.flipped) ...[
          const SizedBox(height: 12),
          Text(
            caseView.cards.firstWhere((card) => card.type == type).label,
            style: textTheme.labelLarge,
          ),
          Text(
            caseView.cards.firstWhere((card) => card.type == type).finding,
            style: textTheme.bodyMedium,
          ),
        ],
      ],
    );
  }
}
