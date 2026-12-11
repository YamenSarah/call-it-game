import 'package:app/bedside/components/patient_look.dart';
import 'package:app/debug/bloc/debug_cubit.dart';
import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/pixel_box.dart';
import 'package:app/ui/widgets/pixel_button.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// The staging-only tools at the bottom of Settings. Shown only when the
/// [DebugCubit] above it is enabled (`kDebugTools`), never in production.
class DebugSection extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<DebugCubit, DebugState>(
    builder: (context, state) {
      final cubit = context.read<DebugCubit>();
      final patient = state.patient;
      return PixelPanel(
        key: const Key('debug-section'),
        style: PixelBoxStyle.warning,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Debug (staging only)', style: GameText.label.onPaper),
            const SizedBox(height: Space.s),
            Row(
              children: [
                _PatientPreview(look: patient),
                const SizedBox(width: Space.m),
                Expanded(
                  child: Text(
                    patient == null
                        ? "Bedside patient: the case's own"
                        : 'Bedside patient: ${patient.label}',
                    key: const Key('debug-patient-label'),
                    style: GameText.bodySmall.onPaper,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.s),
            Row(
              children: [
                Expanded(
                  child: PixelButton(
                    key: const Key('debug-next-patient'),
                    label: 'Next patient',
                    kind: PixelButtonKind.secondary,
                    compact: true,
                    expand: true,
                    onPressed: cubit.nextPatient,
                  ),
                ),
                const SizedBox(width: Space.s),
                Expanded(
                  child: PixelButton(
                    key: const Key('debug-case-patient'),
                    label: "Case's own",
                    kind: PixelButtonKind.secondary,
                    compact: true,
                    expand: true,
                    onPressed: patient == null ? null : cubit.resetPatient,
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
}

/// The chosen patient's sprite at 1x, or an empty box of the same size.
class _PatientPreview extends StatelessWidget {
  const new({required this.look});

  final PatientLook? look;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: PatientLook.width,
    height: PatientLook.height,
    child: switch (look) {
      final look? => Image.asset(
        'assets/images/${look.assetPath}',
        width: PatientLook.width,
        height: PatientLook.height,
        filterQuality: FilterQuality.none,
        excludeFromSemantics: true,
      ),
      null => null,
    },
  );
}
