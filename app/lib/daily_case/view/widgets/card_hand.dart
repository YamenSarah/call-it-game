import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/models/case_models.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// The hand of five workup cards. One gesture: tap a card.
class CardHand extends StatelessWidget {
  const new({required this.state, super.key});

  final CaseState state;

  @override
  Widget build(BuildContext context) {
    final cards = state.caseView!.cards;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          for (final card in cards)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: _WorkupCardButton(
                  card: card,
                  flipped: state.isFlipped(card.type),
                  canPlay:
                      state.tokens > 0 && state.status == CaseStatus.playing,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _WorkupCardButton extends StatelessWidget {
  const new({required this.card, required this.flipped, required this.canPlay});

  final WorkupCard card;
  final bool flipped;
  final bool canPlay;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: flipped ? '${card.label}, played' : 'Play ${card.label}',
      child: Material(
        color: flipped ? colors.surfaceContainerHighest : colors.primary,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          key: Key('card-${card.type.name}'),
          borderRadius: BorderRadius.circular(8),
          onTap: flipped || !canPlay
              ? null
              : () => context.read<CaseBloc>().add(CardPlayed(card.type)),
          child: ConstrainedBox(
            // 44 px minimum tap target (GDD "Phone first").
            constraints: const BoxConstraints(minHeight: 64),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Text(
                  card.label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: flipped ? colors.onSurface : colors.onPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
