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
          theme: buildTheme(),
          home: widget,
        ),
      ),
    );
  }
}
