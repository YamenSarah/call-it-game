import 'dart:math' as math;

import 'package:app/audio/sound_player.dart';
import 'package:app/audio/sound_source.dart';
import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/view/case_page.dart';
import 'package:app/menu/view/title_page.dart';
import 'package:app/office/bloc/office_cubit.dart';
import 'package:app/office/models/intro_scenario.dart';
import 'package:app/office/office_game.dart';
import 'package:app/settings/bloc/settings_cubit.dart';
import 'package:app/settings/data/settings_repository.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every sound and the music are bundled', () async {
    for (final sound in Sfx.values) {
      final data = await rootBundle.load('assets/${sound.asset}');
      expect(data.lengthInBytes, greaterThan(1000), reason: sound.name);
      expect(sound.volume, inInclusiveRange(0.05, 1), reason: sound.name);
    }
    final music = await rootBundle.load(
      'assets/${AudioSoundPlayer.musicAsset}',
    );
    expect(music.lengthInBytes, greaterThan(100000));
  });

  test('off the web a sound comes from the asset bundle', () {
    // The web version asks the engine for the content-hashed URL instead;
    // see sound_source_web.dart.
    final source = soundSource(Sfx.tap.asset);
    expect(source, isA<AssetSource>());
    expect((source as AssetSource).path, 'audio/tap.mp3');
  });

  group('the case', () {
    Future<RecordingSoundPlayer> pumpCase(WidgetTester tester) async {
      final sound = RecordingSoundPlayer();
      final bloc = CaseBloc(repository: FakeCaseRepository())
        ..add(const CaseRequested());
      addTearDown(bloc.close);
      await tester.pumpWithBloc(
        const CasePage(showScene: false),
        bloc: bloc,
        sound: sound,
      );
      await tester.pumpAndSettle();
      return sound;
    }

    Future<void> call(WidgetTester tester, String answer) async {
      await tester.enterText(find.byKey(const Key('call-input')), answer);
      await tester.tap(find.byKey(const Key('call-button')));
      await tester.pumpAndSettle();
    }

    testWidgets('a card flips with a snap', (tester) async {
      final sound = await pumpCase(tester);
      await tester.tap(find.byKey(const Key('card-labs')));
      await tester.pumpAndSettle();
      expect(sound.played, [Sfx.cardFlip]);
    });

    testWidgets('each verdict has its own sound', (tester) async {
      final sound = await pumpCase(tester);
      await call(tester, 'pericarditis');
      expect(sound.played.last, Sfx.wrong);
      await call(tester, 'inferior STEMI');
      expect(sound.played.last, Sfx.correct);
    });
  });

  testWidgets('Start shift plays its jingle and the office starts the music', (
    tester,
  ) async {
    // The logo's pulse line never stops, so pump by the clock.
    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }
    }

    final sound = RecordingSoundPlayer();
    final bloc = CaseBloc(repository: FakeCaseRepository())
      ..add(const CaseRequested());
    addTearDown(bloc.close);
    await tester.pumpWithBloc(
      const TitlePage(showScene: false),
      bloc: bloc,
      sound: sound,
    );
    await settle(tester);
    expect(sound.musicStarted, isFalse);

    await tester.tap(find.byKey(const Key('start-shift')));
    await settle(tester);
    expect(sound.played, [Sfx.startShift]);
    expect(sound.musicStarted, isTrue);

    // A tab opens a sheet: a tap, then the paper.
    await tester.tap(find.byKey(const Key('tab-stats')));
    await settle(tester);
    expect(sound.played.sublist(1), [Sfx.tap, Sfx.sheet]);
  });

  group('the office scenes', () {
    final sound = RecordingSoundPlayer();
    late OfficeCubit office;
    testWithGame<OfficeGame>(
      'a page beeps and a line gets a mumble',
      () {
        office = OfficeCubit();
        addTearDown(office.close);
        return OfficeGame(
          officeCubit: office,
          random: math.Random(3),
          sound: sound,
        );
      },
      (game) async {
        await game.ready();
        office.entered(reducedMotion: false);
        await Future<void>.delayed(Duration.zero);
        expect(office.state.scenario, IntroScenario.pager);
        for (var i = 0; i < 400; i++) {
          game.update(0.05);
          if (i % 4 == 0) await Future<void>.delayed(Duration.zero);
        }
        expect(sound.played, contains(Sfx.talk));
        expect(sound.played.where((s) => s == Sfx.pager), hasLength(3));
      },
    );
  });

  test('settings switch sound and music on the player', () async {
    final settings = SettingsCubit(repository: MemorySettingsRepository());
    addTearDown(settings.close);
    expect(settings.state.sound, isTrue);
    expect(settings.state.music, isTrue);
    await settings.set(Setting.sound, value: false);
    expect(settings.state[Setting.sound], isFalse);
    expect(settings.state[Setting.music], isTrue);
  });
}
