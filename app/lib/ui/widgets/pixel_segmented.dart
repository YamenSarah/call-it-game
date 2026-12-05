import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/pixel_box.dart';
import 'package:app/ui/widgets/pixel_pressable.dart';
import 'package:material_ui/material_ui.dart';

/// One choice in a [PixelSegmented].
class PixelSegment<T> {
  const new({required this.value, required this.label});

  final T value;
  final String label;
}

/// A row of equal tabs where exactly one is chosen: "Today / This week /
/// All time". The chosen one is sage and pressed in.
class PixelSegmented<T> extends StatelessWidget {
  const new({
    required this.segments,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final List<PixelSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (index, segment) in segments.indexed) ...[
        if (index > 0) const SizedBox(width: Space.xs),
        Expanded(
          child: _Segment(
            key: Key('segment-${segment.value}'),
            label: segment.label,
            chosen: segment.value == selected,
            onTap: () => onSelected(segment.value),
          ),
        ),
      ],
    ],
  );
}

class _Segment extends StatelessWidget {
  const new({
    required this.label,
    required this.chosen,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool chosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: chosen,
    label: label,
    excludeSemantics: true,
    child: PixelPressable(
      onTap: chosen ? null : onTap,
      builder: (context, {required pressed}) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: PixelPanel(
          style: chosen ? PixelBoxStyle.sage : PixelBoxStyle.paperInset,
          padding: const EdgeInsets.symmetric(
            horizontal: Space.xs,
            vertical: Space.s,
          ),
          child: Center(
            child: Text(
              label.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GameText.label.copyWith(
                color: chosen ? Palette.ink : Palette.inkSoft,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
