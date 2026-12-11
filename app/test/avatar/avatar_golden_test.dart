@Tags(['golden'])
library;

import 'package:app/avatar/bloc/avatar_cubit.dart';
import 'package:app/avatar/models/doctor.dart';
import 'package:app/avatar/view/avatar_page.dart';
import 'package:app/avatar/view/avatar_sheet.dart';
import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';
import '../helpers/viewports.dart';

/// The first-visit doctor picker and the Settings sheet to change it, at
/// every viewport. Animations are off, so the preview doctor stands still.
/// Update with: flutter test --tags golden --update-goldens
void main() {
  CaseBloc caseBloc() {
    final bloc = CaseBloc(repository: FakeCaseRepository());
    addTearDown(bloc.close);
    return bloc;
  }

  Future<AvatarCubit> avatar(Doctor? picked) async {
    final cubit = AvatarCubit(repository: FakeAvatarRepository(server: picked));
    addTearDown(cubit.close);
    await cubit.load();
    return cubit;
  }

  void stillFrames(WidgetTester tester) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }

  for (final viewport in TestViewport.values) {
    testWidgets('picker page at ${viewport.name}', (tester) async {
      tester.useViewport(viewport);
      stillFrames(tester);
      await tester.pumpWithBloc(
        const AvatarPage(showScene: false),
        bloc: caseBloc(),
        avatar: await avatar(null),
        images: true,
      );
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(AvatarPage),
        matchesGoldenFile('goldens/avatar_page_${viewport.name}.png'),
      );
    });

    testWidgets('picker sheet at ${viewport.name}', (tester) async {
      tester.useViewport(viewport);
      stillFrames(tester);
      await tester.pumpWithBloc(
        Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () => AvatarSheet.show(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
        bloc: caseBloc(),
        avatar: await avatar(Doctor.doctor5),
        images: true,
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/avatar_sheet_${viewport.name}.png'),
      );
    });
  }
}
