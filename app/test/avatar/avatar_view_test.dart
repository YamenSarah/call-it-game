import 'package:app/avatar/bloc/avatar_cubit.dart';
import 'package:app/avatar/models/doctor.dart';
import 'package:app/avatar/view/avatar_page.dart';
import 'package:app/avatar/view/avatar_sheet.dart';
import 'package:app/avatar/view/doctor_preview.dart';
import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/menu/view/title_page.dart';
import 'package:app/office/view/office_page.dart';
import 'package:app/settings/view/settings_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

void main() {
  CaseBloc loadedCase() {
    final bloc = CaseBloc(repository: FakeCaseRepository())
      ..add(const CaseRequested());
    addTearDown(bloc.close);
    return bloc;
  }

  Future<AvatarCubit> avatarOn(FakeAvatarRepository repository) async {
    final cubit = AvatarCubit(repository: repository);
    addTearDown(cubit.close);
    await cubit.load();
    return cubit;
  }

  const fade = Duration(milliseconds: 600);

  group(DoctorPreview, () {
    test('waves first, then breathes, then waves again', () {
      expect(DoctorPreview.frameAt(Duration.zero), 0);
      expect(DoctorPreview.frameAt(const Duration(milliseconds: 990)), 7);
      expect(
        DoctorPreview.frameAt(const Duration(seconds: 1)),
        DoctorPreview.standFrame,
      );
      expect(DoctorPreview.frameAt(const Duration(milliseconds: 5990)), 11);
      expect(DoctorPreview.frameAt(DoctorPreview.cycle), 0);
    });
  });

  group('first visit', () {
    testWidgets('Start shift asks a new player to pick a doctor first', (
      tester,
    ) async {
      final repository = FakeAvatarRepository();
      final avatar = await avatarOn(repository);
      await tester.pumpWithBloc(
        const TitlePage(showScene: false),
        bloc: loadedCase(),
        avatar: avatar,
      );
      await tester.tap(find.byKey(const Key('start-shift')));
      await tester.pump();
      await tester.pump(fade);
      await tester.pump(fade);
      expect(find.byType(AvatarPage), findsOneWidget);
      expect(find.text(AvatarPage.title), findsOneWidget);
      // Six faces, the first one chosen to begin with.
      for (final doctor in Doctor.values) {
        expect(find.byKey(Key('avatar-${doctor.id}')), findsOneWidget);
      }
      expect(
        tester.widget<DoctorPreview>(find.byType(DoctorPreview)).doctor,
        Doctor.fallback,
      );

      await tester.tap(find.byKey(const Key('avatar-doctor_5')));
      await tester.pump();
      expect(
        tester.widget<DoctorPreview>(find.byType(DoctorPreview)).doctor,
        Doctor.doctor5,
      );
      expect(repository.saved, isEmpty, reason: 'not until confirmed');

      await tester.tap(find.byKey(const Key('avatar-confirm')));
      await tester.pump();
      await tester.pump(fade);
      await tester.pump(fade);
      expect(find.byType(OfficePage), findsOneWidget);
      expect(avatar.state.doctor, Doctor.doctor5);
      expect(repository.saved, [Doctor.doctor5]);
    });

    testWidgets('a returning player goes straight to the office', (
      tester,
    ) async {
      final avatar = await avatarOn(
        FakeAvatarRepository(server: Doctor.doctor2),
      );
      await tester.pumpWithBloc(
        const TitlePage(showScene: false),
        bloc: loadedCase(),
        avatar: avatar,
      );
      await tester.tap(find.byKey(const Key('start-shift')));
      await tester.pump();
      await tester.pump(fade);
      await tester.pump(fade);
      expect(find.byType(OfficePage), findsOneWidget);
      expect(find.byType(AvatarPage), findsNothing);
    });
  });

  group(AvatarSheet, () {
    testWidgets('Settings opens it, and a tap picks at once', (tester) async {
      final repository = FakeAvatarRepository(server: Doctor.doctor1);
      final avatar = await avatarOn(repository);
      await tester.pumpWithBloc(
        Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () => SettingsSheet.show(context, showScenes: false),
              child: const Text('open'),
            ),
          ),
        ),
        bloc: loadedCase(),
        avatar: avatar,
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('change-doctor')));
      // The preview never stops waving, so pump for a set time.
      await tester.pump();
      await tester.pump(fade);
      expect(find.byType(AvatarSheet), findsOneWidget);

      await tester.tap(find.byKey(const Key('avatar-doctor_6')));
      await tester.pump();
      expect(avatar.state.doctor, Doctor.doctor6);
      expect(repository.saved, [Doctor.doctor6]);
      expect(
        tester.widget<DoctorPreview>(find.byType(DoctorPreview)).doctor,
        Doctor.doctor6,
      );
    });
  });
}
