import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/pixel_box.dart';
import 'package:app/ui/widgets/pixel_pressable.dart';
import 'package:material_ui/material_ui.dart';

/// An on/off switch with its label and an optional line of help.
class PixelToggle extends StatelessWidget {
  const new({
    required this.label,
    required this.value,
    required this.onChanged,
    this.help,
    super.key,
  });

  final String label;
  final String? help;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
    toggled: value,
    label: label,
    hint: help,
    excludeSemantics: true,
    onTap: () => onChanged(!value),
    child: PixelPressable(
      onTap: () => onChanged(!value),
      builder: (context, {required pressed}) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.xs),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(label, style: GameText.heading.onPaper),
                    if (help case final help?)
                      Text(help, style: GameText.bodySmall.onPaperSoft),
                  ],
                ),
              ),
              const SizedBox(width: Space.m),
              _Track(on: value),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Track extends StatelessWidget {
  const new({required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 52,
    height: 28,
    child: CustomPaint(
      painter: PixelBoxPainter(
        PixelBoxStyle(
          fill: on ? Palette.sage : Palette.paperDeep,
          shade: on ? Palette.sageDeep : Palette.inkSoft,
        ),
      ),
      child: AnimatedAlign(
        duration: const Duration(milliseconds: 120),
        alignment: on ? Alignment.centerRight : Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.all(kPixel * 2),
          child: SizedBox(
            width: 20,
            height: 20,
            child: CustomPaint(painter: PixelBoxPainter(PixelBoxStyle.paper)),
          ),
        ),
      ),
    ),
  );
}
