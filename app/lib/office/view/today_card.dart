import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// The "Today" card in the thumb zone: today's chief complaint and the
/// button into the case. Mirrors the case file in the office scene.
class TodayCard extends StatelessWidget {
  const new({required this.onOpen, super.key});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BlocBuilder<CaseBloc, CaseState>(
      builder: (context, state) {
        final (subtitle, action) = switch (state.status) {
          CaseStatus.initial ||
          CaseStatus.loading => ('Pulling the chart...', null),
          CaseStatus.failure => ("Couldn't load today's case.", null),
          CaseStatus.debrief => (state.caseView!.chiefComplaint, 'See debrief'),
          CaseStatus.playing || CaseStatus.calling => (
            state.caseView!.chiefComplaint,
            state.flipped.isEmpty ? 'See patient' : 'Back to patient',
          ),
        };
        return Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text("Today's case", style: theme.textTheme.labelLarge),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  key: const Key('today-complaint'),
                  style: theme.textTheme.titleMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
                FilledButton(
                  key: const Key('open-case'),
                  onPressed: action == null ? null : onOpen,
                  child: Text(action ?? 'See patient'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
