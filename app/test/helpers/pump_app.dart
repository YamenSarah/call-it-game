import 'package:app/app/app.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

extension PumpApp on WidgetTester {
  /// Pumps [widget] inside the app theme with [bloc] provided above it.
  Future<void> pumpWithBloc<B extends BlocBase<Object?>>(
    Widget widget, {
    required B bloc,
  }) {
    return pumpWidget(
      BlocProvider<B>.value(
        value: bloc,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: testTheme(),
          home: widget,
        ),
      ),
    );
  }
}

/// The app theme, with the emoji subset loaded in flutter_test_config.dart as
/// a fallback so share-grid squares and hearts render in goldens. On the web
/// the engine finds an emoji font by itself.
ThemeData testTheme() {
  final theme = buildTheme();
  return theme.copyWith(
    textTheme: theme.textTheme.apply(
      fontFamilyFallback: const ['NotoColorEmoji'],
    ),
  );
}
