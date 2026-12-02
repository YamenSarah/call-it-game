import 'package:material_ui/material_ui.dart';

/// One of the 16x16 pixel icons in `assets/images/icons/`, drawn at a whole
/// multiple of its size so it stays crisp.
class PixelIcon extends StatelessWidget {
  const new(this.name, {this.scale = 2, this.opacity = 1, super.key});

  /// The file name without `.png`, for example `heart_full`.
  final String name;

  /// Screen pixels per art pixel.
  final int scale;
  final double opacity;

  static const double artSize = 16;

  static String assetFor(String name) => 'assets/images/icons/$name.png';

  @override
  Widget build(BuildContext context) => Image.asset(
    assetFor(name),
    width: artSize * scale,
    height: artSize * scale,
    filterQuality: FilterQuality.none,
    opacity: opacity == 1 ? null : AlwaysStoppedAnimation(opacity),
    excludeFromSemantics: true,
  );
}
