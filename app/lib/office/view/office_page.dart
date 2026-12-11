import 'dart:async';
import 'dart:math' as math;

import 'package:app/audio/sound_player.dart';
import 'package:app/avatar/bloc/avatar_cubit.dart';
import 'package:app/career/view/locker_sheet.dart';
import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/view/case_page.dart';
import 'package:app/league/bloc/league_cubit.dart';
import 'package:app/league/view/league_sheet.dart';
import 'package:app/menu/view/how_to_play_sheet.dart';
import 'package:app/menu/view/tour_sheet.dart';
import 'package:app/office/bloc/office_cubit.dart';
import 'package:app/office/office_game.dart';
import 'package:app/office/view/scene_banner.dart';
import 'package:app/office/view/today_card.dart';
import 'package:app/settings/bloc/settings_cubit.dart';
import 'package:app/settings/data/settings_repository.dart';
import 'package:app/settings/view/settings_sheet.dart';
import 'package:app/stats/bloc/stats_cubit.dart';
import 'package:app/stats/view/stats_sheet.dart';
import 'package:app/ui/fade_route.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/pixel_box.dart';
import 'package:app/ui/widgets/pixel_chip.dart';
import 'package:app/ui/widgets/pixel_tab_bar.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Home screen: the Intern office on top as a living backdrop, and the
/// controls under it in the thumb zone: the Today card into the case and a
/// tab bar for league, stats, locker, help and settings. The player plays
/// through these controls; the room is never tapped.
///
/// Expects a [CaseBloc], [OfficeCubit], [SettingsCubit], [StatsCubit],
/// [LeagueCubit] and, with the scene on, an [AvatarCubit] above it.
class OfficePage extends StatefulWidget {
  const new({this.showScene = true, super.key});

  /// Golden and widget tests turn the Flame scene off; Flame has its own
  /// tests in test/office/.
  final bool showScene;

  /// The controls panel beside the office on a wide window.
  static const double widePanelWidth = 440;

  static const List<PixelTab> tabs = [
    PixelTab(id: 'league', label: 'League', icon: 'trophy'),
    PixelTab(id: 'stats', label: 'Stats', icon: 'stats'),
    PixelTab(id: 'locker', label: 'Locker', icon: 'locker'),
    PixelTab(id: 'help', label: 'How to', icon: 'book'),
    PixelTab(id: 'settings', label: 'Settings', icon: 'gear'),
  ];

  @override
  State<OfficePage> createState() => _OfficePageState();
}

class _OfficePageState extends State<OfficePage> {
  bool _entered = false;

  /// The tour opened (or was ruled out) this visit.
  bool _tourHandled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_entered) return;
    _entered = true;
    final settings = context.read<SettingsCubit>().state;
    final invited = context.read<LeagueCubit>().state.inviteCode != null;
    if (settings.loaded && !settings.tourSeen && !invited) {
      // A new player: the tour first, then the opening scene, so the scene
      // plays to someone who knows what the office is for.
      _tourHandled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_tourThenScene());
      });
    } else {
      _enterScene();
    }
    unawaited(context.read<StatsCubit>().refresh());
    // The player tapped Start shift to get here, so browsers allow sound.
    SoundScope.of(context).startMusic();
    // Opened from an invite link: show the invite once the office is up.
    if (invited) {
      // Drop ?league= from the address bar so a reload is a normal visit.
      if (kIsWeb) {
        unawaited(
          SystemNavigator.routeInformationUpdated(
            uri: Uri(path: '/'),
            replace: true,
          ),
        );
      }
      // The invite comes first; the tour waits for another visit.
      _tourHandled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(LeagueSheet.show(context));
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowTour());
  }

  void _enterScene() => context.read<OfficeCubit>().entered(
    reducedMotion: _reducedMotion(context),
  );

  Future<void> _tourThenScene() async {
    await _showTour();
    if (mounted) _enterScene();
  }

  /// A new player gets the first-shift tour before the opening scene (see
  /// [didChangeDependencies]). This catches the rare one whose settings
  /// were still loading then: the tour follows the scene instead of
  /// covering it.
  void _maybeShowTour() {
    if (_tourHandled || !mounted) return;
    final settings = context.read<SettingsCubit>().state;
    if (!settings.loaded) return;
    if (settings.tourSeen ||
        context.read<OfficeCubit>().state.phase == OfficePhase.intro) {
      if (settings.tourSeen) _tourHandled = true;
      return;
    }
    _tourHandled = true;
    unawaited(_showTour());
  }

  Future<void> _showTour() async {
    await TourSheet.show(context);
    if (mounted) {
      unawaited(
        context.read<SettingsCubit>().set(Setting.tourSeen, value: true),
      );
    }
  }

  /// The player's own setting, or the device's.
  static bool _reducedMotion(BuildContext context) =>
      context.read<SettingsCubit>().state.reducedMotion ||
      MediaQuery.disableAnimationsOf(context);

  Future<void> _openCase() async {
    // The case lives in the app-wide CaseBloc, so the route needs nothing.
    await Navigator.of(context)
        .push(fadeRoute<void>((_) => CasePage(showScene: widget.showScene)));
    // Back from the case: a finished one changes the streak.
    if (mounted) unawaited(context.read<StatsCubit>().refresh());
  }

  void _openTab(PixelTab tab) {
    unawaited(switch (tab.id) {
      'league' => LeagueSheet.show(context),
      'stats' => StatsSheet.show(context),
      'locker' => LockerSheet.show(context),
      'help' => HowToPlaySheet.show(context, onTour: _showTour),
      _ => SettingsSheet.show(context),
    });
  }

  @override
  Widget build(BuildContext context) {
    final scene = AspectRatio(
      aspectRatio: OfficeGame.logicalWidth / OfficeGame.logicalHeight,
      child: widget.showScene
          ? _OfficeScene(officeCubit: context.read<OfficeCubit>())
          : const ColoredBox(color: Palette.nightSoft),
    );
    final controls = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TodayCard(onOpen: _openCase),
        const SizedBox(height: Space.s),
        PixelTabBar(tabs: OfficePage.tabs, onSelected: _openTab),
      ],
    );
    return MultiBlocListener(
      listeners: [
        BlocListener<SettingsCubit, SettingsState>(
          listenWhen: (before, after) =>
              before.reducedMotion != after.reducedMotion,
          listener: (context, _) => context
              .read<OfficeCubit>()
              .setReducedMotion(reducedMotion: _reducedMotion(context)),
        ),
        BlocListener<SettingsCubit, SettingsState>(
          listenWhen: (before, after) => before.loaded != after.loaded,
          listener: (_, _) => _maybeShowTour(),
        ),
        BlocListener<OfficeCubit, OfficeState>(
          listenWhen: (before, after) => before.phase != after.phase,
          listener: (_, _) => _maybeShowTour(),
        ),
      ],
      child: Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Rotated phones, laptops and desktops: the office and a
              // panel of controls side by side, centred together so a wide
              // window has even margins instead of a stretched gap.
              if (constraints.maxWidth > constraints.maxHeight * 1.2) {
                final panelWidth = math.min(
                  OfficePage.widePanelWidth,
                  constraints.maxWidth / 2,
                );
                final sceneHeight = constraints.maxHeight - 2 * Space.s;
                final sceneWidth = math.min(
                  sceneHeight *
                      OfficeGame.logicalWidth /
                      OfficeGame.logicalHeight,
                  constraints.maxWidth - panelWidth - Space.xl - 2 * Space.s,
                );
                return Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(width: sceneWidth, child: scene),
                      const SizedBox(width: Space.xl),
                      SizedBox(
                        width: panelWidth - Space.s,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const _Hud(),
                            const SizedBox(height: Space.s),
                            // Fixed height, so the card under it does not
                            // jump when the scene ends.
                            const SizedBox(
                              height: 48,
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: SceneBanner(),
                              ),
                            ),
                            const SizedBox(height: Space.s),
                            controls,
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Padding(
                        padding: EdgeInsets.fromLTRB(
                          Space.m,
                          Space.s,
                          Space.m,
                          0,
                        ),
                        child: _Hud(),
                      ),
                      Expanded(
                        child: Center(child: _Stage(scene: scene)),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          Space.m,
                          Space.xs,
                          Space.m,
                          Space.m,
                        ),
                        child: controls,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Rank on the left, shift streak on the right, both from the server's
/// stats.
class _Hud extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      BlocBuilder<StatsCubit, StatsState>(
        buildWhen: (before, after) =>
            before.stats.career.rank != after.stats.career.rank,
        builder: (context, state) => PixelChip(
          key: const Key('rank-chip'),
          label: state.stats.career.rank.name,
          icon: 'medical_cross',
          style: PixelBoxStyle.night,
          onNight: true,
        ),
      ),
      const Spacer(),
      BlocBuilder<StatsCubit, StatsState>(
        builder: (context, state) => Semantics(
          label: '${state.stats.currentStreak}-shift streak',
          excludeSemantics: true,
          child: PixelChip(
            key: const Key('streak-chip'),
            label: 'Streak',
            value: '${state.stats.currentStreak}',
            icon: 'flame',
            style: PixelBoxStyle.night,
            onNight: true,
          ),
        ),
      ),
    ],
  );
}

/// The scene with the banner over its top edge.
class _Stage extends StatelessWidget {
  const new({required this.scene});

  final Widget scene;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.topCenter,
    children: [
      scene,
      // Lined up with the HUD chips above it.
      const Positioned(
        left: Space.m,
        right: Space.m,
        top: Space.xs,
        child: SceneBanner(),
      ),
    ],
  );
}

class _OfficeScene extends StatefulWidget {
  const new({required this.officeCubit});

  final OfficeCubit officeCubit;

  @override
  State<_OfficeScene> createState() => _OfficeSceneState();
}

class _OfficeSceneState extends State<_OfficeScene> {
  // The game outlives rebuilds.
  late final OfficeGame _game = OfficeGame(
    officeCubit: widget.officeCubit,
    sound: SoundScope.of(context),
    doctor: context.read<AvatarCubit>().state.shown,
  );

  @override
  Widget build(BuildContext context) => BlocListener<AvatarCubit, AvatarState>(
    listenWhen: (before, after) => before.shown != after.shown,
    listener: (_, state) => unawaited(_game.setDoctor(state.shown)),
    child: Semantics(
      label: 'Your office.',
      image: true,
      child: IgnorePointer(child: GameWidget(game: _game)),
    ),
  );
}
