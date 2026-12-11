import 'package:app/account/data/account_repository.dart';
import 'package:app/account/view/reset_account_sheet.dart';
import 'package:app/bedside/components/patient_look.dart';
import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/debug/bloc/debug_cubit.dart';
import 'package:app/settings/bloc/settings_cubit.dart';
import 'package:app/settings/data/settings_repository.dart';
import 'package:app/settings/view/settings_sheet.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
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

class _FakeAccount implements AccountRepository {
  int resets = 0;
  bool fail = false;

  @override
  Future<void> reset() async {
    resets++;
    if (fail) throw Exception('offline');
  }
}

void main() {
  group(DebugCubit, () {
    test('cycles through the new set of patients only, then wraps', () {
      final cubit = DebugCubit(enabled: true);
      addTearDown(cubit.close);
      final seen = <PatientLook?>[];
      for (var i = 0; i < PatientLook.newSet.length + 1; i++) {
        cubit.nextPatient();
        seen.add(cubit.state.patient);
      }
      expect(seen.take(PatientLook.newSet.length), PatientLook.newSet);
      expect(seen.last, PatientLook.newSet.first);
      expect(
        PatientLook.newSet,
        isNot(contains(anyOf(PatientLook.olderMan, PatientLook.youngWoman))),
      );

      cubit.resetPatient();
      expect(cubit.state.patient, isNull);
    });
  });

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

    testWidgets('hides the debug tools unless they are on', (tester) async {
      final bloc = CaseBloc(repository: FakeCaseRepository());
      addTearDown(bloc.close);
      await tester.pumpWithBloc(
        const Scaffold(body: SettingsSheet(showScenes: false)),
        bloc: bloc,
      );
      expect(find.byKey(const Key('debug-section')), findsNothing);
      expect(find.byKey(const Key('reset-account')), findsOneWidget);
    });

    testWidgets('on staging, cycles the bedside patient', (tester) async {
      final bloc = CaseBloc(repository: FakeCaseRepository());
      final debug = DebugCubit(enabled: true);
      addTearDown(bloc.close);
      addTearDown(debug.close);
      await tester.pumpWithBloc(
        const Scaffold(
          body: SingleChildScrollView(child: SettingsSheet(showScenes: false)),
        ),
        bloc: bloc,
        debug: debug,
      );
      expect(find.byKey(const Key('debug-section')), findsOneWidget);
      expect(find.text("Bedside patient: the case's own"), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('debug-next-patient')));
      await tester.tap(find.byKey(const Key('debug-next-patient')));
      await tester.pump();
      expect(debug.state.patient, PatientLook.newSet.first);
      expect(find.text('Bedside patient: man beard'), findsOneWidget);

      await tester.tap(find.byKey(const Key('debug-next-patient')));
      await tester.pump();
      expect(debug.state.patient, PatientLook.newSet[1]);

      await tester.tap(find.byKey(const Key('debug-case-patient')));
      await tester.pump();
      expect(debug.state.patient, isNull);
    });
  });

  group(ResetAccountSheet, () {
    Future<void> pumpSheet(
      WidgetTester tester,
      _FakeAccount account,
      VoidCallback reload,
    ) async {
      final bloc = CaseBloc(repository: FakeCaseRepository());
      addTearDown(bloc.close);
      await tester.pumpWithBloc(
        RepositoryProvider<AccountRepository>.value(
          value: account,
          child: Scaffold(body: ResetAccountSheet(reload: reload)),
        ),
        bloc: bloc,
      );
    }

    testWidgets('resets and reloads only once confirmed', (tester) async {
      final account = _FakeAccount();
      var reloads = 0;
      await pumpSheet(tester, account, () => reloads++);
      expect(account.resets, 0);

      await tester.tap(find.byKey(const Key('reset-account-confirm')));
      await tester.pumpAndSettle();
      expect(account.resets, 1);
      expect(reloads, 1);
    });

    testWidgets('says so and stays when the server is unreachable', (
      tester,
    ) async {
      final account = _FakeAccount()..fail = true;
      var reloads = 0;
      await pumpSheet(tester, account, () => reloads++);

      await tester.tap(find.byKey(const Key('reset-account-confirm')));
      await tester.pumpAndSettle();
      expect(account.resets, 1);
      expect(reloads, 0);
      expect(find.byKey(const Key('reset-account-error')), findsOneWidget);
    });
  });

  group(HttpAccountRepository, () {
    test(
      'asks the server to forget the player and clears the device',
      () async {
        SharedPreferences.setMockInitialValues({'flutter.sound': false});
        final requests = <http.Request>[];
        final repository = HttpAccountRepository(
          baseUri: Uri.parse('https://example.test/'),
          client: MockClient((request) async {
            requests.add(request);
            return http.Response('', 204);
          }),
        );
        await repository.reset();
        expect(requests.single.method, 'POST');
        expect(requests.single.url.path, '/api/me/reset');
        expect(requests.single.headers['content-type'], contains('json'));
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getKeys(), isEmpty);
      },
    );

    test('keeps the device as it was when the server fails', () async {
      SharedPreferences.setMockInitialValues({'flutter.sound': false});
      final repository = HttpAccountRepository(
        baseUri: Uri.parse('https://example.test/'),
        client: MockClient((_) async => http.Response('', 500)),
      );
      await expectLater(repository.reset(), throwsException);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('sound'), isFalse);
    });
  });
}
