import 'package:app/account/view/reset_account_sheet.dart';
import 'package:app/avatar/view/avatar_sheet.dart';
import 'package:app/debug/bloc/debug_cubit.dart';
import 'package:app/debug/view/debug_section.dart';
import 'package:app/office/bloc/office_cubit.dart';
import 'package:app/settings/bloc/settings_cubit.dart';
import 'package:app/settings/data/settings_repository.dart';
import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/pixel_button.dart';
import 'package:app/ui/widgets/pixel_sheet.dart';
import 'package:app/ui/widgets/pixel_toggle.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Settings: your doctor, sound, music, reduced motion, replaying the
/// office scenes, resetting the account and, on staging, the debug tools.
/// Expects a [SettingsCubit], an `AvatarCubit` and a [DebugCubit] above it
/// (an `AccountRepository` too, once Reset account is pressed); with
/// [showScenes] also an [OfficeCubit].
class SettingsSheet extends StatelessWidget {
  const new({this.showScenes = true, super.key});

  /// Offer "Play the next scene". Off on the title screen, where there is
  /// no office behind the sheet to play it in.
  final bool showScenes;

  static Future<void> show(BuildContext context, {bool showScenes = true}) =>
      PixelSheet.show<void>(
        context,
        title: 'Settings',
        icon: 'gear',
        builder: (_) => SettingsSheet(showScenes: showScenes),
      );

  @override
  Widget build(BuildContext context) => Column(
    key: const Key('settings-sheet'),
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PixelButton(
        key: const Key('change-doctor'),
        label: 'Change your doctor',
        icon: 'stethoscope',
        kind: PixelButtonKind.secondary,
        expand: true,
        onPressed: () => AvatarSheet.show(context),
      ),
      const SizedBox(height: Space.m),
      for (final (setting, label, help) in const [
        (Setting.sound, 'Sound effects', null),
        (Setting.music, 'Music', 'Plays quietly in the office.'),
      ]) ...[
        BlocBuilder<SettingsCubit, SettingsState>(
          builder: (context, state) => PixelToggle(
            key: Key('setting-${setting.name}'),
            label: label,
            help: help,
            value: state[setting],
            onChanged: (value) =>
                context.read<SettingsCubit>().set(setting, value: value),
          ),
        ),
        const SizedBox(height: Space.m),
      ],
      BlocBuilder<SettingsCubit, SettingsState>(
        builder: (context, state) => PixelToggle(
          key: const Key('reduced-motion'),
          label: 'Reduced motion',
          help: 'Skips the office scenes and keeps the room still.',
          value: state.reducedMotion,
          onChanged: (value) =>
              context.read<SettingsCubit>().setReducedMotion(value: value),
        ),
      ),
      if (showScenes) ...[
        const SizedBox(height: Space.m),
        // Off under reduced motion, in the game or on the device.
        BlocBuilder<SettingsCubit, SettingsState>(
          builder: (context, state) => PixelButton(
            key: const Key('play-next-scene'),
            label: 'Play the next scene',
            icon: 'clock',
            kind: PixelButtonKind.secondary,
            expand: true,
            onPressed:
                state.reducedMotion || MediaQuery.disableAnimationsOf(context)
                ? null
                : () {
                    context.read<OfficeCubit>().playNextScene();
                    Navigator.of(context).pop();
                  },
          ),
        ),
      ],
      const SizedBox(height: Space.m),
      PixelButton(
        key: const Key('reset-account'),
        label: 'Reset account',
        icon: 'door',
        kind: PixelButtonKind.secondary,
        expand: true,
        onPressed: () => ResetAccountSheet.show(context),
      ),
      if (context.read<DebugCubit>().enabled) ...[
        const SizedBox(height: Space.m),
        const DebugSection(),
      ],
      const SizedBox(height: Space.l),
      Text(
        'Cases are written and reviewed by physicians for learning. '
        'They are not medical advice.',
        style: GameText.bodySmall.onPaperSoft,
      ),
    ],
  );
}
