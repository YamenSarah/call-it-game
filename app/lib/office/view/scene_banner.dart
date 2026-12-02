import 'package:app/office/bloc/office_cubit.dart';
import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/pixel_box.dart';
import 'package:app/ui/widgets/pixel_button.dart';
import 'package:app/ui/widgets/pixel_icon.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// The strip over the office: while the opening scene plays, its time and
/// title with a Skip button; afterwards the scene's closing line.
class SceneBanner extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<OfficeCubit, OfficeState>(
    builder: (context, state) {
      final scenario = state.scenario;
      return AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: switch (state.phase) {
          OfficePhase.closed => const SizedBox.shrink(),
          OfficePhase.intro => Row(
            key: const Key('scene-banner-intro'),
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: PixelPanel(
                  style: PixelBoxStyle.night,
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.s,
                    vertical: Space.xs,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const PixelIcon('clock', scale: 1),
                      const SizedBox(width: Space.s),
                      Flexible(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: scenario.time.toUpperCase(),
                                style: GameText.numberSmall,
                              ),
                              TextSpan(
                                text: ' · ${scenario.title}'.toUpperCase(),
                              ),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GameText.label.onNight,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: Space.s),
              PixelButton(
                key: const Key('skip-scene'),
                label: 'Skip',
                kind: PixelButtonKind.quiet,
                compact: true,
                onPressed: () => context.read<OfficeCubit>().introFinished(),
              ),
            ],
          ),
          OfficePhase.idle => Align(
            key: ValueKey('scene-caption-${scenario.name}'),
            alignment: Alignment.topLeft,
            child: Text(
              scenario.caption,
              maxLines: 2,
              style: GameText.label.onNightSoft,
            ),
          ),
        },
      );
    },
  );
}
