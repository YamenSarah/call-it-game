import 'dart:async';

import 'package:app/account/data/account_repository.dart';
import 'package:app/app/brand.dart';
import 'package:app/audio/sound_player.dart';
import 'package:app/avatar/bloc/avatar_cubit.dart';
import 'package:app/avatar/data/avatar_repository.dart';
import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/data/case_repository.dart';
import 'package:app/debug/bloc/debug_cubit.dart';
import 'package:app/diagnosis/bloc/diagnosis_list_cubit.dart';
import 'package:app/diagnosis/data/diagnosis_repository.dart';
import 'package:app/league/bloc/league_cubit.dart';
import 'package:app/league/data/league_repository.dart';
import 'package:app/menu/view/splash_page.dart';
import 'package:app/office/bloc/office_cubit.dart';
import 'package:app/office/models/intro_scenario.dart';
import 'package:app/settings/bloc/settings_cubit.dart';
import 'package:app/settings/data/settings_repository.dart';
import 'package:app/stats/bloc/stats_cubit.dart';
import 'package:app/stats/data/stats_repository.dart';
import 'package:app/ui/theme.dart';
import 'package:app/ui/ui_scale.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

export 'package:app/ui/theme.dart' show buildTheme;

/// Root widget. Repositories are injected so tests can pass fakes.
///
/// The app opens on the splash screen, then the title menu, then the
/// office. The blocs live here, above the navigator, so every screen sees
/// the same case, office, stats and settings.
class App extends StatelessWidget {
  const new({
    required this.caseRepository,
    required this.diagnosisRepository,
    required this.statsRepository,
    required this.settingsRepository,
    required this.leagueRepository,
    required this.avatarRepository,
    required this.accountRepository,
    required this.debugTools,
    this.inviteCode,
    this.soundPlayer = const SilentSoundPlayer(),
    this.showScene = true,
    super.key,
  });

  /// Plays effects and music; silent unless `main` passes the real one.
  final SoundPlayer soundPlayer;

  final CaseRepository caseRepository;
  final DiagnosisRepository diagnosisRepository;
  final StatsRepository statsRepository;
  final SettingsRepository settingsRepository;
  final LeagueRepository leagueRepository;
  final AvatarRepository avatarRepository;
  final AccountRepository accountRepository;

  /// Show the debug tools in Settings: staging only (`kDebugTools`).
  final bool debugTools;

  /// The league code from an invite link the game was opened with. The
  /// office opens the league sheet on it.
  final String? inviteCode;

  /// Widget tests turn the Flame scenes off.
  final bool showScene;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: caseRepository),
        RepositoryProvider.value(value: accountRepository),
      ],
      child: MultiBlocProvider(
        providers: [
          // Not lazy: the case, the vocabulary and the settings load while
          // the splash and title screens are up, before anything reads them.
          BlocProvider(
            lazy: false,
            create: (_) =>
                CaseBloc(repository: caseRepository)
                  ..add(const CaseRequested()),
          ),
          BlocProvider(
            lazy: false,
            create: (_) {
              final cubit = DiagnosisListCubit(repository: diagnosisRepository);
              unawaited(cubit.load());
              return cubit;
            },
          ),
          BlocProvider(
            lazy: false,
            create: (_) {
              final cubit = SettingsCubit(repository: settingsRepository);
              unawaited(cubit.load());
              return cubit;
            },
          ),
          // Not lazy either: Start shift needs to know whether this is a
          // first visit, so the doctor picker can come first.
          BlocProvider(
            lazy: false,
            create: (_) {
              final cubit = AvatarCubit(repository: avatarRepository);
              unawaited(cubit.load());
              return cubit;
            },
          ),
          BlocProvider(create: (_) => StatsCubit(repository: statsRepository)),
          BlocProvider(
            create: (_) => LeagueCubit(
              repository: leagueRepository,
              inviteCode: inviteCode,
            ),
          ),
          BlocProvider(create: (_) => DebugCubit(enabled: debugTools)),
          BlocProvider(
            create: (_) =>
                OfficeCubit(scenario: IntroScenario.forDay(DateTime.now())),
          ),
        ],
        child: SoundScope(
          player: soundPlayer,
          child: _SoundSettings(
            player: soundPlayer,
            child: MaterialApp(
              title: kGameName,
              debugShowCheckedModeBanner: false,
              theme: buildTheme(),
              builder: UiScale.builder,
              home: SplashPage(showScene: showScene),
            ),
          ),
        ),
      ),
    );
  }
}

/// Keeps the [SoundPlayer] in step with the settings, and quiet while the
/// app is in the background.
class _SoundSettings extends StatefulWidget {
  const new({required this.player, required this.child});

  final SoundPlayer player;
  final Widget child;

  @override
  State<_SoundSettings> createState() => _SoundSettingsState();
}

class _SoundSettingsState extends State<_SoundSettings> {
  AppLifecycleListener? _lifecycle;

  void _apply(SettingsState settings) =>
      widget.player.configure(sound: settings.sound, music: settings.music);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      // Not on `inactive`: that is only a window that lost focus.
      onStateChange: (state) => widget.player.setPaused(
        paused:
            state != AppLifecycleState.resumed &&
            state != AppLifecycleState.inactive,
      ),
    );
    _apply(context.read<SettingsCubit>().state);
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocListener<SettingsCubit, SettingsState>(
        listener: (_, settings) => _apply(settings),
        child: widget.child,
      );
}
