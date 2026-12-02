import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:material_ui/material_ui.dart';

class DebriefPanel extends StatelessWidget {
  const new({required this.state, super.key});

  final CaseState state;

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
        Text(debrief.diagnosis, style: textTheme.headlineSmall),
        const SizedBox(height: 4),
        Text('Score ${debrief.score}', style: textTheme.titleMedium),
        const SizedBox(height: 16),
        Text(debrief.pearl, style: textTheme.bodyLarge),
        const SizedBox(height: 8),
        Text('— ${debrief.author}', style: textTheme.bodySmall),
      ],
    );
  }
}
