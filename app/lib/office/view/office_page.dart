import 'dart:async';
import 'dart:math' as math;

import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/view/case_page.dart';
import 'package:app/menu/view/how_to_play_sheet.dart';
import 'package:app/menu/view/league_sheet.dart';
import 'package:app/office/bloc/office_cubit.dart';
import 'package:app/office/office_game.dart';
import 'package:app/office/view/scene_banner.dart';
import 'package:app/office/view/today_card.dart';
import 'package:app/settings/bloc/settings_cubit.dart';
import 'package:app/settings/view/settings_sheet.dart';
import 'package:app/stats/bloc/stats_cubit.dart';
import 'package:app/stats/view/stats_sheet.dart';
import 'package:app/ui/fade_route.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/pixel_box.dart';
import 'package:app/ui/widgets/pixel_chip.dart';
import 'package:app/ui/widgets/pixel_tab_bar.dart';
import 'package:flame/game.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Home screen: the Intern office on top as a living backdrop, and the
/// controls under it in the thumb zone: the Today card into the case and a
/// tab bar for league, stats, help and settings. The player plays through
/// these controls; the room is never tapped.
///
/// Expects a [CaseBloc], [OfficeCubit], [SettingsCubit] and [StatsCubit]
/// above it in the tree.
class OfficePage extends StatefulWidget {
  const new({this.showScene = true, super.key});

  /// Golden and widget tests turn the Flame scene off; Flame has its own
  /// tests in test/office/.
  final bool showScene;

  static const List<PixelTab> tabs = [
    PixelTab(id: 'league', label: 'League', icon: 'trophy'),
    PixelTab(id: 'stats', label: 'Stats', icon: 'stats'),
    PixelTab(id: 'help', label: 'How to', icon: 'book'),
    PixelTab(id: 'settings', label: 'Settings', icon: 'gear'),
  ];

  @override
  State<OfficePage> createState() => _OfficePageState();
}

class _OfficePageState extends State<OfficePage> {
  bool _entered = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_entered) return;
    _entered = true;
    context.read<OfficeCubit>().entered(reducedMotion: _reducedMotion(context));
    unawaited(context.read<StatsCubit>().refresh());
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
      'help' => HowToPlaySheet.show(context),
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
    return BlocListener<SettingsCubit, SettingsState>(
      listenWhen: (before, after) =>
          before.reducedMotion != after.reducedMotion,
      listener: (context, _) => context.read<OfficeCubit>().setReducedMotion(
        reducedMotion: _reducedMotion(context),
      ),
      child: Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Rotated phones and laptops: office left, controls right.
              if (constraints.maxWidth > constraints.maxHeight * 1.2) {
                return Row(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(Space.s),
                        child: Center(child: _Stage(scene: scene)),
                      ),
                    ),
                    SizedBox(
                      width: math.min(
                        kMaxContentWidth,
                        constraints.maxWidth / 2,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(Space.m),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const _Hud(),
                            const SizedBox(height: Space.s),
                            controls,
                          ],
                        ),
                      ),
                    ),
                  ],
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

/// Rank on the left, shift streak on the right.
class _Hud extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const PixelChip(
        key: Key('rank-chip'),
        label: 'Intern',
        icon: 'medical_cross',
        style: PixelBoxStyle.night,
        onNight: true,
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
  late final OfficeGame _game = OfficeGame(officeCubit: widget.officeCubit);

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Your office.',
    image: true,
    child: IgnorePointer(child: GameWidget(game: _game)),
  );
}
