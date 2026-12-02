import 'package:material_ui/material_ui.dart';

/// A route that fades through the night background: the game's screen
/// change. Reduced motion (the platform's setting) cuts instead.
PageRoute<T> fadeRoute<T>(WidgetBuilder builder) => PageRouteBuilder<T>(
  transitionDuration: const Duration(milliseconds: 280),
  reverseTransitionDuration: const Duration(milliseconds: 200),
  pageBuilder: (context, _, _) => builder(context),
  transitionsBuilder: (context, animation, _, child) =>
      MediaQuery.disableAnimationsOf(context)
      ? child
      : FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
);
