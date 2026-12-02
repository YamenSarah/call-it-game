import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/diagnosis/bloc/diagnosis_list_cubit.dart';
import 'package:app/diagnosis/search/diagnosis_search.dart';
import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/pixel_box.dart';
import 'package:app/ui/widgets/pixel_button.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Diagnosis entry with suggestions from the diagnosis vocabulary
/// ([DiagnosisListCubit]). Picking a suggestion only fills the field; the
/// player still presses Call it, and Enter always calls what is typed, so a
/// suggestion never spends a heart by itself. That is also why no suggestion
/// is shown as highlighted. Free text still works, and the server judges
/// every call.
class CallBox extends StatefulWidget {
  const new({required this.enabled, super.key});

  final bool enabled;

  /// Most suggestions shown at once.
  static const int maxSuggestions = 6;

  @override
  State<CallBox> createState() => _CallBoxState();
}

class _CallBoxState extends State<CallBox> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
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
    final search = context.select<DiagnosisListCubit, DiagnosisSearch>(
      (cubit) => cubit.state.search,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.m, 0, Space.m, Space.m),
      child: Row(
        children: [
          Expanded(
            child: RawAutocomplete<DiagnosisMatch>(
              textEditingController: _controller,
              focusNode: _focusNode,
              // The call box sits at the bottom of the screen.
              optionsViewOpenDirection: OptionsViewOpenDirection.up,
              displayStringForOption: (match) => match.diagnosis.name,
              optionsBuilder: (value) => widget.enabled
                  ? search.suggest(value.text)
                  : const <DiagnosisMatch>[],
              fieldViewBuilder: (context, controller, focusNode, _) =>
                  TextField(
                    key: const Key('call-input'),
                    controller: controller,
                    focusNode: focusNode,
                    enabled: widget.enabled,
                    autocorrect: false,
                    style: GameText.body.onPaper,
                    decoration: const InputDecoration(
                      hintText: 'Your diagnosis',
                    ),
                    onSubmitted: (_) => _submit(),
                  ),
              optionsViewBuilder: (context, onSelected, options) =>
                  _Suggestions(options: options, onSelected: onSelected),
            ),
          ),
          const SizedBox(width: 8),
          PixelButton(
            key: const Key('call-button'),
            label: 'Call it',
            onPressed: widget.enabled ? _submit : null,
          ),
        ],
      ),
    );
  }
}

class _Suggestions extends StatelessWidget {
  const new({required this.options, required this.onSelected});

  final Iterable<DiagnosisMatch> options;
  final AutocompleteOnSelected<DiagnosisMatch> onSelected;

  @override
  Widget build(BuildContext context) {
    final list = options.toList();
    return Align(
      alignment: Alignment.bottomLeft,
      child: PixelPanel(
        key: const Key('call-suggestions'),
        padding: EdgeInsets.zero,
        // Inside the panel, so hover and focus ink shows over the paper.
        child: Material(
          type: MaterialType.transparency,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 240),
            child: ListView.builder(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              itemCount: list.length,
              itemBuilder: (context, index) {
                final match = list[index];
                final alias = match.matchedAlias;
                return ListTile(
                  key: Key('call-suggestion-$index'),
                  dense: true,
                  minTileHeight: 48,
                  title: Text(
                    match.diagnosis.name,
                    style: GameText.body.onPaper,
                  ),
                  subtitle: alias == null
                      ? null
                      : Text(alias, style: GameText.bodySmall.onPaperSoft),
                  onTap: () => onSelected(match),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
