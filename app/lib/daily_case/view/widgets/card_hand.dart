import 'package:app/audio/sound_player.dart';
import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/models/case_models.dart';
import 'package:app/daily_case/view/widgets/card_art.dart';
import 'package:app/daily_case/view/widgets/order_sheet.dart';
import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/pixel_box.dart';
import 'package:app/ui/widgets/pixel_icon.dart';
import 'package:app/ui/widgets/pixel_pressable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// The hand of five workup cards. One gesture: tap a card. In flip mode it
/// turns over; in pick mode it opens that card's order sheet.
class CardHand extends StatelessWidget {
  const new({required this.state, super.key});

  final CaseState state;

  @override
  Widget build(BuildContext context) {
    final cards = state.caseView!.cards;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.s, vertical: 6),
      child: Row(
        children: [
          for (final card in cards)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: state.isPick
                    ? _WorkupCardButton(
                        card: card,
                        flipped: false,
                        canPlay: state.status == CaseStatus.playing,
                        orders: state.ordersFor(card.type).length,
                        onPlay: () => OrderSheet.show(context, card),
                      )
                    : _WorkupCardButton(
                        card: card,
                        flipped: state.isFlipped(card.type),
                        canPlay:
                            state.tokens > 0 &&
                            state.status == CaseStatus.playing,
                      ),
              ),
            ),
        ],
      ),
    );
  }
}

class _WorkupCardButton extends StatelessWidget {
  const new({
    required this.card,
    required this.flipped,
    required this.canPlay,
    this.orders,
    this.onPlay,
  });

  final WorkupCard card;
  final bool flipped;
  final bool canPlay;

  /// Pick mode: how many items this card has ordered.
  final int? orders;

  /// Pick mode: opens the order sheet instead of flipping.
  final VoidCallback? onPlay;

  static const int _depth = 2;

  /// In the hand: a raised amber card.
  static const PixelBoxStyle _inHand = PixelBoxStyle(
    fill: Palette.amber,
    highlight: Palette.amberLight,
    base: Palette.amberDeep,
    depth: _depth,
  );

  /// Played: lying flat on the table.
  static const PixelBoxStyle _played = PixelBoxStyle(
    fill: Palette.nightSoft,
    outline: Palette.nightDeep,
    base: Palette.nightSoft,
    depth: _depth,
  );

  /// Out of tokens: still in the hand, but spent.
  static const PixelBoxStyle _spent = PixelBoxStyle(
    fill: Palette.paperDeep,
    outline: Palette.inkSoft,
    base: Palette.inkSoft,
    depth: _depth,
  );

  @override
  Widget build(BuildContext context) {
    final playable = !flipped && canPlay;
    const lift = _depth * kPixel;
    void play() {
      if (onPlay case final open?) {
        open();
      } else {
        context.read<CaseBloc>().add(CardPlayed(card.type));
      }
    }

    final count = orders ?? 0;
    return Semantics(
      button: true,
      enabled: playable,
      label: flipped
          ? '${card.label}, played'
          : orders != null
          ? 'Open ${card.label}${count > 0 ? ', $count ordered' : ''}'
          : 'Play ${card.label}',
      excludeSemantics: true,
      onTap: playable ? play : null,
      child: PixelPressable(
        key: Key('card-${card.type.name}'),
        onTap: playable ? play : null,
        sound: onPlay != null ? Sfx.tap : Sfx.cardFlip,
        builder: (context, {required pressed}) {
          final down = flipped || pressed;
          return CustomPaint(
            painter: PixelBoxPainter(
              flipped ? _played : (canPlay ? _inHand : _spent),
              pressed: down,
            ),
            child: ConstrainedBox(
              // 44 px minimum tap target (GDD "Phone first").
              constraints: const BoxConstraints(minHeight: 68),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  4,
                  (down ? lift : 0) + 6,
                  4,
                  (down ? 0 : lift) + 6,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PixelIcon(
                          flipped ? 'check' : card.type.icon,
                          opacity: flipped ? 0.7 : 1,
                        ),
                        if (count > 0)
                          Text(
                            '$count',
                            key: Key('card-${card.type.name}-count'),
                            style: GameText.numberSmall.copyWith(
                              color: Palette.ink,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      // Word joiners keep "X-ray" on one line: a label
                      // breaks between words, not at a hyphen.
                      card.label.replaceAll('-', '\u2060-\u2060'),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GameText.labelSmall.copyWith(
                        color: flipped
                            ? Palette.creamSoft
                            : (canPlay ? Palette.ink : Palette.inkSoft),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
