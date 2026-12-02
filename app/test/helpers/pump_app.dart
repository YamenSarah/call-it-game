import 'dart:async';

import 'package:app/app/app.dart';
import 'package:app/diagnosis/bloc/diagnosis_list_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';

extension PumpApp on WidgetTester {
  /// Pumps [widget] inside the app theme with [bloc] provided above it,
  /// and a [DiagnosisListCubit] for the call box's suggestions ([diagnoses],
  /// or one loading [kTestDiagnoses] when not given).
  Future<void> pumpWithBloc<B extends BlocBase<Object?>>(
    Widget widget, {
    required B bloc,
    DiagnosisListCubit? diagnoses,
  }) {
    return pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<B>.value(value: bloc),
          if (diagnoses != null)
            BlocProvider.value(value: diagnoses)
          else
            BlocProvider(
              create: (_) {
                final cubit = DiagnosisListCubit(
                  repository: FakeDiagnosisRepository(),
                );
                unawaited(cubit.load());
                return cubit;
              },
            ),
        ],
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
