import 'package:app/avatar/bloc/avatar_cubit.dart';
import 'package:app/avatar/view/avatar_picker.dart';
import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/pixel_sheet.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Change your doctor later, from Settings. A tap picks at once; the
/// office behind the sheet swaps them in. Expects an [AvatarCubit].
class AvatarSheet extends StatelessWidget {
  const new({super.key});

  static Future<void> show(BuildContext context) => PixelSheet.show<void>(
    context,
    title: 'Your doctor',
    icon: 'stethoscope',
    builder: (_) => const AvatarSheet(),
  );

  @override
  Widget build(BuildContext context) => Column(
    key: const Key('avatar-sheet'),
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Who stands in for you in the office.',
        style: GameText.body.onPaperSoft,
      ),
      const SizedBox(height: Space.m),
      Center(
        child: FittedBox(
          child: BlocBuilder<AvatarCubit, AvatarState>(
            builder: (context, state) => AvatarPicker(
              selected: state.shown,
              onSelected: context.read<AvatarCubit>().pick,
            ),
          ),
        ),
      ),
    ],
  );
}
