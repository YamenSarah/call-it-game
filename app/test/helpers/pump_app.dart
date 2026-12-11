import 'dart:async';
import 'dart:convert';

import 'package:app/app/app.dart';
import 'package:app/audio/sound_player.dart';
import 'package:app/avatar/bloc/avatar_cubit.dart';
import 'package:app/avatar/models/doctor.dart';
import 'package:app/debug/bloc/debug_cubit.dart';
import 'package:app/diagnosis/bloc/diagnosis_list_cubit.dart';
import 'package:app/league/bloc/league_cubit.dart';
import 'package:app/office/bloc/office_cubit.dart';
import 'package:app/settings/bloc/settings_cubit.dart';
import 'package:app/settings/data/settings_repository.dart';
import 'package:app/stats/bloc/stats_cubit.dart';
import 'package:app/ui/ui_scale.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';

extension PumpApp on WidgetTester {
  /// Pumps [widget] inside the app theme with [bloc] provided above it,
  /// and the app-wide cubits every screen expects: a [DiagnosisListCubit]
  /// for the call box's suggestions ([diagnoses], or one loading
  /// [kTestDiagnoses]), and an [OfficeCubit], [SettingsCubit] and
  /// [StatsCubit], [LeagueCubit], [AvatarCubit] and [DebugCubit] ([office],
  /// [settings], [stats], [leagues], [avatar], [debug], or ones on fakes; the
  /// default debug tools are off, as in production).
  /// [sound] hears what the screen plays; without it the screen is silent.
  /// Goldens pass [images] so icons are decoded and show up.
  Future<void> pumpWithBloc<B extends BlocBase<Object?>>(
    Widget widget, {
    required B bloc,
    DiagnosisListCubit? diagnoses,
    OfficeCubit? office,
    SettingsCubit? settings,
    StatsCubit? stats,
    LeagueCubit? leagues,
    AvatarCubit? avatar,
    DebugCubit? debug,
    SoundPlayer sound = const SilentSoundPlayer(),
    bool images = false,
  }) async {
    await pumpWidget(
      SoundScope(
        player: sound,
        child: MultiBlocProvider(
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
            if (office != null)
              BlocProvider.value(value: office)
            else
              BlocProvider(create: (_) => OfficeCubit()),
            if (settings != null)
              BlocProvider.value(value: settings)
            else
              BlocProvider(
                create: (_) =>
                    SettingsCubit(repository: MemorySettingsRepository()),
              ),
            if (stats != null)
              BlocProvider.value(value: stats)
            else
              BlocProvider(
                create: (_) => StatsCubit(repository: FakeStatsRepository()),
              ),
            if (leagues != null)
              BlocProvider.value(value: leagues)
            else
              BlocProvider(
                create: (_) => LeagueCubit(repository: FakeLeagueRepository()),
              ),
            if (avatar != null)
              BlocProvider.value(value: avatar)
            else
              // A returning player, so screens go straight on.
              BlocProvider(
                lazy: false,
                create: (_) {
                  final cubit = AvatarCubit(
                    repository: FakeAvatarRepository(server: Doctor.fallback),
                  );
                  unawaited(cubit.load());
                  return cubit;
                },
              ),
            if (debug != null)
              BlocProvider.value(value: debug)
            else
              BlocProvider(create: (_) => DebugCubit()),
          ],
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: testTheme(),
            builder: UiScale.builder,
            home: widget,
          ),
        ),
      ),
    );
    if (images) await loadUiImages();
  }

  /// Decodes every bundled UI image (icons, title art) so goldens show
  /// them. Image decoding is real async work, which a widget test only
  /// does inside [runAsync]. Call after the first pump, then pump again.
  Future<void> loadUiImages() async {
    final context = element(find.byType(MaterialApp));
    await runAsync(() async {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      for (final asset in manifest.listAssets()) {
        if (asset.startsWith('assets/images/icons/') ||
            asset.startsWith('assets/images/ui/') ||
            asset.startsWith('assets/images/avatars/') ||
            asset.startsWith('assets/images/bedside/patients/')) {
          await precacheImage(AssetImage(asset), context);
        }
      }
    });
    await pump();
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

/// Used by tests that read a bundled JSON file directly.
Future<Map<String, dynamic>> loadJsonAsset(String key) async =>
    jsonDecode(await rootBundle.loadString(key)) as Map<String, dynamic>;
