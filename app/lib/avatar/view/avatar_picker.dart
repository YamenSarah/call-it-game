import 'package:app/avatar/models/doctor.dart';
import 'package:app/avatar/view/doctor_preview.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/pixel_box.dart';
import 'package:app/ui/widgets/pixel_pressable.dart';
import 'package:material_ui/material_ui.dart';

/// Pick a doctor: their six faces in a grid on the left, and the chosen one
/// at full height on the right, waving. No gender question on purpose
/// (Yamen, Dec 11, 2026): just six people to choose from.
class AvatarPicker extends StatelessWidget {
  const new({required this.selected, required this.onSelected, super.key});

  final Doctor selected;
  final ValueChanged<Doctor> onSelected;

  /// Faces are cut [faceSize] art pixels square and drawn at 2x.
  static const double faceSize = 28;
  static const int faceScale = 2;
  static const int columns = 2;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var row = 0; row < Doctor.values.length / columns; row++) ...[
            if (row > 0) const SizedBox(height: Space.s),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var column = 0; column < columns; column++) ...[
                  if (column > 0) const SizedBox(width: Space.s),
                  _Face(
                    doctor: Doctor.values[row * columns + column],
                    index: row * columns + column,
                    chosen: Doctor.values[row * columns + column] == selected,
                    onTap: onSelected,
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
      const SizedBox(width: Space.m),
      PixelPanel(
        key: const Key('avatar-preview'),
        style: PixelBoxStyle.paperInset,
        padding: EdgeInsets.zero,
        child: DoctorPreview(doctor: selected),
      ),
    ],
  );
}

class _Face extends StatelessWidget {
  const new({
    required this.doctor,
    required this.index,
    required this.chosen,
    required this.onTap,
  });

  final Doctor doctor;
  final int index;
  final bool chosen;
  final ValueChanged<Doctor> onTap;

  @override
  Widget build(BuildContext context) {
    const side = AvatarPicker.faceSize * AvatarPicker.faceScale;
    return Semantics(
      button: true,
      selected: chosen,
      label: 'Doctor ${index + 1}. ${doctor.description}',
      excludeSemantics: true,
      child: PixelPressable(
        key: Key('avatar-${doctor.id}'),
        onTap: () => onTap(doctor),
        builder: (context, {required pressed}) => PixelPanel(
          style: chosen ? PixelBoxStyle.sage : PixelBoxStyle.paperInset,
          padding: EdgeInsets.zero,
          child: Image.asset(
            doctor.faceAsset,
            width: side,
            height: side,
            filterQuality: FilterQuality.none,
            excludeFromSemantics: true,
          ),
        ),
      ),
    );
  }
}
