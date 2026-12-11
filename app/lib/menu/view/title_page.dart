import 'dart:async';
import 'dart:math' as math;

import 'package:app/audio/sound_player.dart';
import 'package:app/avatar/bloc/avatar_cubit.dart';
import 'package:app/avatar/view/avatar_page.dart';
import 'package:app/menu/view/how_to_play_sheet.dart';
import 'package:app/menu/view/welcome_sheet.dart';
import 'package:app/office/view/office_page.dart';
import 'package:app/settings/bloc/settings_cubit.dart';
import 'package:app/settings/data/settings_repository.dart';
import 'package:app/settings/view/settings_sheet.dart';
import 'package:app/ui/fade_route.dart';
import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/game_logo.dart';
import 'package:app/ui/widgets/pixel_button.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// The title menu: the hospital at night, the logo, and Start shift.
class TitlePage extends StatelessWidget {
  const new({this.showScene = true, super.key});

  /// Passed on to the office; tests turn the Flame scene off.
  final bool showScene;

  /// The key art, 300x224 pixel art (docs/art.md).
  static const String artAsset = 'assets/images/ui/title_hospital.png';
  static const double artAspect = 300 / 224;

  /// How long Start shift waits for a slow server to say whether this
  /// player has picked a doctor before going on without asking.
  static const Duration avatarWait = Duration(seconds: 3);

  /// To the office, by way of the welcome and the doctor picker on a first
  /// visit.
  Future<void> _start(BuildContext context) async {
    final navigator = Navigator.of(context);
    final avatar = context.read<AvatarCubit>();
    // Settings load from the device while the splash plays, so they are
    // in by now; if not, the player goes on without the welcome.
    final settings = context.read<SettingsCubit>();
    if (settings.state.loaded && !settings.state.welcomeSeen) {
      await WelcomeSheet.show(navigator.context);
      unawaited(settings.set(Setting.welcomeSeen, value: true));
      if (!navigator.mounted) return;
    }
    if (!avatar.state.loaded) {
      // Gives up on a timeout, or when the cubit closes first.
      await avatar.stream
          .firstWhere((state) => state.loaded, orElse: () => avatar.state)
          .timeout(avatarWait, onTimeout: () => avatar.state);
    }
    if (!navigator.mounted) return;
    navigator.pushReplacement(
      fadeRoute<void>(
        (_) => avatar.state.needsPick
            ? AvatarPage(showScene: showScene)
            : OfficePage(showScene: showScene),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final menu = _Menu(onStart: () => _start(context));
    return Scaffold(
      backgroundColor: Palette.sky,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Rotated phones and laptops: art left, menu right.
            if (constraints.maxWidth > constraints.maxHeight * 1.2) {
              return Row(
                children: [
                  const Expanded(child: _KeyArt(showLogo: false)),
                  SizedBox(
                    width: math.min(kMaxContentWidth, constraints.maxWidth / 2),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Space.xl),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          GameLogo(
                            size: constraints.maxHeight < 400 ? 40 : 60,
                            animate: !MediaQuery.disableAnimationsOf(context),
                          ),
                          const SizedBox(height: Space.l),
                          menu,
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
                  children: [
                    const Expanded(child: _KeyArt()),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        Space.xl,
                        Space.m,
                        Space.xl,
                        Space.l,
                      ),
                      child: menu,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The hospital, bottom-aligned so the sky grows upward on tall screens,
/// with the logo in the sky.
class _KeyArt extends StatelessWidget {
  const new({this.showLogo = true});

  final bool showLogo;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Align(
        alignment: Alignment.bottomCenter,
        child: AspectRatio(
          aspectRatio: TitlePage.artAspect,
          child: Image.asset(
            TitlePage.artAsset,
            fit: BoxFit.fill,
            filterQuality: FilterQuality.none,

            excludeFromSemantics: true,
          ),
        ),
      ),
      if (showLogo)
        Align(
          alignment: const Alignment(0, -0.82),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: GameLogo(animate: !MediaQuery.disableAnimationsOf(context)),
          ),
        ),
    ],
  );
}

class _Menu extends StatefulWidget {
  const new({required this.onStart});

  final Future<void> Function() onStart;

  @override
  State<_Menu> createState() => _MenuState();
}

class _MenuState extends State<_Menu> {
  /// Start shift was pressed and is waiting to leave: one press only.
  bool _starting = false;

  Future<void> _start() async {
    setState(() => _starting = true);
    try {
      await widget.onStart();
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PixelButton(
        key: const Key('start-shift'),
        label: 'Start shift',
        expand: true,
        sound: Sfx.startShift,
        onPressed: _starting ? null : _start,
      ),
      const SizedBox(height: Space.s),
      Row(
        children: [
          Expanded(
            child: PixelButton(
              key: const Key('menu-how-to-play'),
              label: 'How to play',
              kind: PixelButtonKind.quiet,
              expand: true,
              onPressed: () => HowToPlaySheet.show(context),
            ),
          ),
          const SizedBox(width: Space.s),
          Expanded(
            child: PixelButton(
              key: const Key('menu-settings'),
              label: 'Settings',
              kind: PixelButtonKind.quiet,
              expand: true,
              onPressed: () => SettingsSheet.show(context, showScenes: false),
            ),
          ),
        ],
      ),
      const SizedBox(height: Space.m),
      Text(
        'One patient a day. Make the call.',
        textAlign: TextAlign.center,
        style: GameText.label.onNightSoft,
      ),
    ],
  );
}
