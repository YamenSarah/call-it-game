import 'package:app/account/data/account_repository.dart';
import 'package:app/account/view/page_reload.dart';
import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/pixel_button.dart';
import 'package:app/ui/widgets/pixel_sheet.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Asks before resetting the account, then resets it and reloads the page,
/// so the game starts over as a brand new player. Expects an
/// [AccountRepository] above it.
class ResetAccountSheet extends StatefulWidget {
  const new({this.reload = reloadPage, super.key});

  /// Called once the account is reset. Tests pass their own.
  final VoidCallback reload;

  static Future<void> show(BuildContext context) => PixelSheet.show<void>(
    context,
    title: 'Reset account',
    icon: 'door',
    builder: (_) => const ResetAccountSheet(),
  );

  @override
  State<ResetAccountSheet> createState() => _ResetAccountSheetState();
}

class _ResetAccountSheetState extends State<ResetAccountSheet> {
  bool _busy = false;
  bool _failed = false;

  Future<void> _reset() async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      await context.read<AccountRepository>().reset();
    } on Object {
      if (mounted) {
        setState(() {
          _busy = false;
          _failed = true;
        });
      }
      return;
    }
    widget.reload();
  }

  @override
  Widget build(BuildContext context) => Column(
    key: const Key('reset-account-sheet'),
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'This starts you over as a new player. Your doctor, rank, streak, '
        'stats, leagues and settings on this device are all forgotten, '
        'and it cannot be undone.',
        style: GameText.body.onPaper,
      ),
      if (_failed) ...[
        const SizedBox(height: Space.m),
        Text(
          "Couldn't reach the hospital. Check your connection and try again.",
          key: const Key('reset-account-error'),
          style: GameText.bodySmall.onPaperSoft,
        ),
      ],
      const SizedBox(height: Space.l),
      PixelButton(
        key: const Key('reset-account-confirm'),
        label: _busy ? 'Resetting...' : 'Reset and start over',
        icon: 'door',
        expand: true,
        onPressed: _busy ? null : _reset,
      ),
      const SizedBox(height: Space.m),
      PixelButton(
        key: const Key('reset-account-cancel'),
        label: 'Keep my account',
        kind: PixelButtonKind.secondary,
        expand: true,
        onPressed: _busy ? null : () => Navigator.of(context).pop(),
      ),
    ],
  );
}
