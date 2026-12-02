import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/view/widgets/card_art.dart';
import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/pixel_box.dart';
import 'package:app/ui/widgets/pixel_chip.dart';
import 'package:app/ui/widgets/pixel_icon.dart';
import 'package:material_ui/material_ui.dart';

/// The patient's chart: the complaint, vitals, then each played card's
/// finding in the order played. Clinical text is real text, never pixel
/// font (GDD "Phone first").
class FindingsPanel extends StatefulWidget {
  const new({required this.state, super.key});

  final CaseState state;

  @override
  State<FindingsPanel> createState() => _FindingsPanelState();
}

class _FindingsPanelState extends State<FindingsPanel> {
  final ScrollController _scroll = ScrollController();

  @override
  void didUpdateWidget(FindingsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A new finding goes at the bottom: bring it into view.
    if (widget.state.flipped.length > oldWidget.state.flipped.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_scroll.hasClients) return;
        final end = _scroll.position.maxScrollExtent;
        if (MediaQuery.disableAnimationsOf(context)) {
          _scroll.jumpTo(end);
        } else {
          _scroll.animateTo(
            end,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final caseView = state.caseView!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.m, Space.s, Space.m, 0),
      child: PixelPanel(
        padding: EdgeInsets.zero,
        child: ListView(
          controller: _scroll,
          padding: const EdgeInsets.all(Space.m),
          children: [
            Text(
              caseView.chiefComplaint,
              style: GameText.body.onPaper.copyWith(
                fontWeight: FontWeight.w800,
                fontVariations: const [FontVariation.weight(800)],
              ),
            ),
            const SizedBox(height: Space.s),
            Wrap(
              spacing: Space.xs,
              runSpacing: Space.xs,
              children: [
                for (final entry in caseView.vitals.entries)
                  PixelChip(label: entry.key, value: entry.value),
              ],
            ),
            if (state.flipped.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: Space.m),
                child: Text(
                  'Play a card to start the workup, or call it now.',
                  key: const Key('findings-hint'),
                  style: GameText.body.onPaperSoft,
                ),
              ),
            for (final type in state.flipped)
              Padding(
                padding: const EdgeInsets.only(top: Space.m),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PixelIcon(type.icon, scale: 1),
                    const SizedBox(width: Space.s),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            caseView.cards
                                .firstWhere((card) => card.type == type)
                                .label
                                .toUpperCase(),
                            style: GameText.label.onPaperSoft,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            caseView.cards
                                .firstWhere((card) => card.type == type)
                                .finding,
                            style: GameText.body.onPaper,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
