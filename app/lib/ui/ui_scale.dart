import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Shows the whole app larger on big windows, so a desktop player gets the
/// same game at a comfortable size instead of phone-sized buttons in a sea
/// of background.
///
/// Screens are laid out for a window of `size / scale` and painted `scale`
/// times larger. The scale only takes the steps in [steps], so the UI
/// kit's 2 px chrome (`kPixel`) stays a whole number of screen pixels
/// (3 at 1.5x). Pixel text is only exactly on its grid at 1x and 2x.
/// Put it in `MaterialApp.builder` ([UiScale.builder]) so sheets and
/// dialogs scale with their screens.
class UiScale extends StatelessWidget {
  const new({required this.child, super.key});

  final Widget child;

  /// The window a screen is designed to fill at scale 1: a small laptop.
  static const Size design = Size(800, 520);

  /// The scales used, largest first.
  static const List<double> steps = [2, 1.5, 1];

  /// For `MaterialApp.builder`.
  static Widget builder(BuildContext context, Widget? child) =>
      UiScale(child: child ?? const SizedBox.shrink());

  /// The scale for a window of [size]: the largest step at which the
  /// window still holds the [design] size.
  static double of(Size size) {
    final fit = math.min(
      size.width / design.width,
      size.height / design.height,
    );
    return steps.firstWhere((step) => fit >= step, orElse: () => 1);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final scale = of(media.size);
    if (scale == 1) return child;
    final size = media.size / scale;
    return FittedBox(
      child: SizedBox.fromSize(
        size: size,
        child: MediaQuery(
          data: media.copyWith(
            size: size,
            padding: media.padding / scale,
            viewPadding: media.viewPadding / scale,
            viewInsets: media.viewInsets / scale,
          ),
          child: child,
        ),
      ),
    );
  }
}
