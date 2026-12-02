import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Free-text diagnosis entry. Autocomplete over the diagnosis vocabulary is
/// a later task; the server already accepts synonyms.
class CallBox extends StatefulWidget {
  const new({required this.enabled, super.key});

  final bool enabled;

  @override
  State<CallBox> createState() => _CallBoxState();
}

class _CallBoxState extends State<CallBox> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final answer = _controller.text.trim();
    if (answer.isEmpty || !widget.enabled) return;
    context.read<CaseBloc>().add(DiagnosisCalled(answer));
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              key: const Key('call-input'),
              controller: _controller,
              enabled: widget.enabled,
              decoration: const InputDecoration(
                hintText: 'Your diagnosis',
                border: OutlineInputBorder(),
              ),
              onSubmitted: (_) => _submit(),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            key: const Key('call-button'),
            onPressed: widget.enabled ? _submit : null,
            child: const Text('Call it'),
          ),
        ],
      ),
    );
  }
}
