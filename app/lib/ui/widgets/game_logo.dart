import 'package:app/app/brand.dart';
import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/pulse_line.dart';
import 'package:material_ui/material_ui.dart';

/// The game's name in the pixel face with a hard drop shadow and an ECG
/// trace under it. The name comes from [kGameName] (docs/renaming.md).
class GameLogo extends StatelessWidget {
  const new({this.size = 60, this.animate = true, super.key});

  /// Font size of the name: a multiple of 10, the logo face's pixel grid.
  final double size;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final style = GameText.logo.copyWith(fontSize: size);
    final drop = (size / 15).roundToDouble();
    return Semantics(
      header: true,
      label: kGameName,
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            children: [
              Transform.translate(
                offset: Offset(drop, drop),
                child: Text(
                  kGameName.toUpperCase(),
                  style: style.copyWith(color: Palette.woodDark),
                ),
              ),
              Text(
                kGameName.toUpperCase(),
                style: style.copyWith(color: Palette.amberLight),
              ),
            ],
          ),
          const SizedBox(height: Space.xs),
          PulseLine(width: size * 3.2, animate: animate),
        ],
      ),
    );
  }
}
