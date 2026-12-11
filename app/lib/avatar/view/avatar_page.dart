import 'dart:async';
import 'dart:math' as math;

import 'package:app/audio/sound_player.dart';
import 'package:app/avatar/bloc/avatar_cubit.dart';
import 'package:app/avatar/models/doctor.dart';
import 'package:app/avatar/view/avatar_picker.dart';
import 'package:app/office/view/office_page.dart';
import 'package:app/ui/fade_route.dart';
import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/pixel_box.dart';
import 'package:app/ui/widgets/pixel_button.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// A new player's first stop after Start shift: pick the doctor who will be
/// them in the office, then on to the office and its opening scene. Shown
/// once; the pick can be changed in Settings. Expects an [AvatarCubit].
class AvatarPage extends StatefulWidget {
  const new({this.showScene = true, super.key});

  /// Passed on to the office; tests turn the Flame scene off.
  final bool showScene;

  static const String title = "Who's on shift?";
  static const String help =
      'Pick your doctor. You can change this any time in Settings.';

  @override
  State<AvatarPage> createState() => _AvatarPageState();
}

class _AvatarPageState extends State<AvatarPage> {
  late Doctor _selected = context.read<AvatarCubit>().state.shown;

  void _confirm() {
    unawaited(context.read<AvatarCubit>().pick(_selected));
    Navigator.of(context).pushReplacement(
      fadeRoute<void>((_) => OfficePage(showScene: widget.showScene)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final picker = PixelPanel(
      padding: const EdgeInsets.all(Space.s),
      child: AvatarPicker(
        selected: _selected,
        onSelected: (doctor) => setState(() => _selected = doctor),
      ),
    );
    final heading = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          AvatarPage.title,
          textAlign: TextAlign.center,
          style: GameText.title.onNight,
        ),
        const SizedBox(height: Space.s),
        Text(
          AvatarPage.help,
          textAlign: TextAlign.center,
          style: GameText.body.onNightSoft,
        ),
      ],
    );
    final button = PixelButton(
      key: const Key('avatar-confirm'),
      label: 'Start shift',
      icon: 'medical_cross',
      expand: true,
      sound: Sfx.startShift,
      onPressed: _confirm,
    );
    return Scaffold(
      key: const Key('avatar-page'),
      backgroundColor: Palette.night,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Rotated phones and laptops: picker left, words and button right.
            if (constraints.maxWidth > constraints.maxHeight * 1.2) {
              return Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(Space.l),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FittedBox(child: picker),
                      const SizedBox(width: Space.xl),
                      SizedBox(
                        width: math.min(320, constraints.maxWidth / 3),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            heading,
                            const SizedBox(height: Space.l),
                            button,
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(Space.l),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      heading,
                      const SizedBox(height: Space.l),
                      Center(child: FittedBox(child: picker)),
                      const SizedBox(height: Space.l),
                      button,
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
