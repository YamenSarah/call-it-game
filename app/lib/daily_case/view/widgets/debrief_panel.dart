import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/models/case_models.dart';
import 'package:app/daily_case/share/share_grid.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// The end of the case: result label, diagnosis, score, hearts lost, the
/// share grid with a copy button, then the teaching pearl.
class DebriefPanel extends StatelessWidget {
  const new({required this.state, this.today, super.key});

  final CaseState state;

  /// The date printed in the copied share text. Defaults to now; tests pin it.
  final DateTime? today;

  static String heartsLine(CaseState state) {
    final lost = state.heartsLost;
    final hearts = switch (lost) {
      0 => 'No hearts lost',
      1 => 'Lost 1 heart',
      _ => 'Lost $lost hearts',
    };
    final near = state.nearMisses;
    if (near == 0) return hearts;
    return '$hearts · $near near ${near == 1 ? 'miss' : 'misses'}';
  }

  @override
  Widget build(BuildContext context) {
    final debrief = state.debrief;
    final textTheme = Theme.of(context).textTheme;
    if (debrief == null) {
      return const Center(child: Text('Transferred. Better luck tomorrow.'));
    }
    return ListView(
      key: const Key('debrief'),
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          debrief.label,
          key: const Key('result-label'),
          style: textTheme.headlineSmall,
        ),
        const SizedBox(height: 4),
        Text(debrief.diagnosis, style: textTheme.titleLarge),
        const SizedBox(height: 4),
        Text('Score ${debrief.score}', style: textTheme.titleMedium),
        Text(
          heartsLine(state),
          key: const Key('hearts-lost'),
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: 12),
        _ShareCard(state: state, debrief: debrief, today: today),
        const SizedBox(height: 16),
        Text(debrief.pearl, style: textTheme.bodyLarge),
        const SizedBox(height: 8),
        Text('— ${debrief.author}', style: textTheme.bodySmall),
      ],
    );
  }
}

class _ShareCard extends StatelessWidget {
  const new({required this.state, required this.debrief, this.today});

  final CaseState state;
  final Debrief debrief;
  final DateTime? today;

  Future<void> _copy(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(
      ClipboardData(
        text: ShareGrid.text(state, debrief, today ?? DateTime.now()),
      ),
    );
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Copied. Paste it in your group chat.')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: Text(
                ShareGrid.grid(state, debrief),
                key: const Key('share-grid'),
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              key: const Key('share-button'),
              onPressed: () => _copy(context),
              icon: const Icon(Icons.copy),
              label: const Text('Share'),
            ),
          ],
        ),
      ),
    );
  }
}
