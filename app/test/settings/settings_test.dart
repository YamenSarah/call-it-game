import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/settings/bloc/settings_cubit.dart';
import 'package:app/settings/data/settings_repository.dart';
import 'package:app/settings/view/settings_sheet.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

class _BrokenStorage implements SettingsRepository {
  @override
  Future<bool> load(Setting setting) async => throw StateError('no storage');

  @override
  Future<void> save(Setting setting, {required bool value}) async =>
      throw StateError('no storage');
}

void main() {
  group(SettingsCubit, () {
    blocTest<SettingsCubit, SettingsState>(
      'loads what was saved',
      build: () => SettingsCubit(
        repository: MemorySettingsRepository(reducedMotion: true),
      ),
      act: (cubit) => cubit.load(),
      expect: () => const [
        SettingsState(reducedMotion: true),
        SettingsState(reducedMotion: true, loaded: true),
      ],
    );

    test('saves a change', () async {
      final repository = MemorySettingsRepository();
      final cubit = SettingsCubit(repository: repository);
      addTearDown(cubit.close);

      await cubit.setReducedMotion(value: true);
      expect(cubit.state.reducedMotion, isTrue);
      expect(repository.values[Setting.reducedMotion], isTrue);

      await cubit.set(Setting.music, value: false);
      expect(cubit.state.music, isFalse);
      expect(cubit.state.sound, isTrue);
      expect(repository.values[Setting.music], isFalse);
    });

    test('still works when storage is blocked', () async {
      final cubit = SettingsCubit(repository: _BrokenStorage());
      addTearDown(cubit.close);

      await cubit.load();
      expect(cubit.state, const SettingsState(loaded: true));
      await cubit.setReducedMotion(value: true);
      expect(cubit.state.reducedMotion, isTrue);
    });
  });

  group(PrefsSettingsRepository, () {
    test('defaults to motion and sound on and remembers a change', () async {
      SharedPreferences.setMockInitialValues({});
      final repository = PrefsSettingsRepository();

      expect(await repository.load(Setting.reducedMotion), isFalse);
      expect(await repository.load(Setting.sound), isTrue);
      expect(await repository.load(Setting.music), isTrue);
      await repository.save(Setting.reducedMotion, value: true);
      await repository.save(Setting.sound, value: false);
      final again = PrefsSettingsRepository();
      expect(await again.load(Setting.reducedMotion), isTrue);
      expect(await again.load(Setting.sound), isFalse);
    });
  });

  group(SettingsSheet, () {
    testWidgets('the toggle changes the setting', (tester) async {
      final bloc = CaseBloc(repository: FakeCaseRepository());
      final settings = SettingsCubit(repository: MemorySettingsRepository());
      addTearDown(bloc.close);
      addTearDown(settings.close);
      await tester.pumpWithBloc(
        const Scaffold(body: SettingsSheet(showScenes: false)),
        bloc: bloc,
        settings: settings,
      );

      // No office behind the title screen's sheet to play a scene in.
      expect(find.byKey(const Key('play-next-scene')), findsNothing);
      expect(find.textContaining('not medical advice'), findsOneWidget);

      await tester.tap(find.byKey(const Key('reduced-motion')));
      await tester.pumpAndSettle();
      expect(settings.state.reducedMotion, isTrue);

      await tester.tap(find.byKey(const Key('reduced-motion')));
      await tester.pumpAndSettle();
      expect(settings.state.reducedMotion, isFalse);

      await tester.tap(find.byKey(const Key('setting-sound')));
      await tester.pumpAndSettle();
      expect(settings.state.sound, isFalse);
      await tester.tap(find.byKey(const Key('setting-music')));
      await tester.pumpAndSettle();
      expect(settings.state.music, isFalse);
    });
  });
}
