import 'dart:async';

import 'package:app/league/bloc/league_cubit.dart';
import 'package:app/league/models/league.dart';
import 'package:app/ui/share/native_share.dart';
import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/pixel_box.dart';
import 'package:app/ui/widgets/pixel_button.dart';
import 'package:app/ui/widgets/pixel_icon.dart';
import 'package:app/ui/widgets/pixel_pressable.dart';
import 'package:app/ui/widgets/pixel_segmented.dart';
import 'package:app/ui/widgets/pixel_sheet.dart';
import 'package:app/ui/widgets/pulse_line.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// What the sheet shows when the player has no invite open.
enum _Mode { board, create, join }

/// Private leagues: the board of the league on show, an invite the player
/// opened, or the forms to start or join one. Opens from the office's tab
/// bar, and by itself when the game was opened from an invite link.
/// Expects a [LeagueCubit] above it.
class LeagueSheet extends StatefulWidget {
  const new({super.key});

  static Future<void> show(BuildContext context) {
    unawaited(context.read<LeagueCubit>().load());
    return PixelSheet.show<void>(
      context,
      title: 'League',
      icon: 'trophy',
      builder: (_) => const LeagueSheet(),
    );
  }

  @override
  State<LeagueSheet> createState() => _LeagueSheetState();
}

class _LeagueSheetState extends State<LeagueSheet> {
  _Mode _mode = _Mode.board;

  void _setMode(_Mode mode) {
    context.read<LeagueCubit>().clearError();
    setState(() => _mode = mode);
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<LeagueCubit, LeagueState>(
    builder: (context, state) {
      final Widget body;
      if (state.inviteCode != null) {
        body = state.invite == null
            ? const _Loading()
            : _InviteForm(invite: state.invite!, state: state);
      } else if (state.leagues.isEmpty &&
          state.status != LeagueStatus.ready &&
          state.status != LeagueStatus.failure) {
        body = const _Loading();
      } else if (_mode == _Mode.join) {
        body = _JoinForm(state: state, onBack: () => _setMode(_Mode.board));
      } else if (_mode == _Mode.create || state.leagues.isEmpty) {
        body = _CreateForm(
          state: state,
          onJoin: () => _setMode(_Mode.join),
          onBack: state.leagues.isEmpty ? null : () => _setMode(_Mode.board),
          onCreated: () => _setMode(_Mode.board),
        );
      } else {
        body = _BoardView(
          state: state,
          onCreate: () => _setMode(_Mode.create),
          onJoin: () => _setMode(_Mode.join),
        );
      }
      return Column(
        key: const Key('league-sheet'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (state.status == LeagueStatus.failure && state.leagues.isEmpty)
            const _Note('Couldn’t reach the server. Try again in a moment.'),
          if (state.error case final error?)
            _Note(error, key: const Key('league-error')),
          body,
        ],
      );
    },
  );
}

class _Loading extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: Space.xl),
    child: Center(
      child: PulseLine(
        color: Palette.amberDeep,
        animate: !MediaQuery.disableAnimationsOf(context),
      ),
    ),
  );
}

/// A line about something that went wrong.
class _Note extends StatelessWidget {
  const new(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.m),
    child: PixelPanel(
      style: PixelBoxStyle.warning,
      child: Text(text, style: GameText.bodySmall.onPaper),
    ),
  );
}

/// A labelled text box for a name or a code.
class _Field extends StatelessWidget {
  const new({
    required this.label,
    required this.controller,
    required this.maxLength,
    this.hint,
    this.upperCase = false,
    this.onSubmitted,
    super.key,
  });

  final String label;
  final String? hint;
  final TextEditingController controller;
  final int maxLength;
  final bool upperCase;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: Space.m),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label.toUpperCase(), style: GameText.label.onPaperSoft),
        const SizedBox(height: Space.xs),
        TextField(
          controller: controller,
          autocorrect: false,
          style: GameText.body.onPaper,
          textCapitalization: upperCase
              ? TextCapitalization.characters
              : TextCapitalization.words,
          inputFormatters: [LengthLimitingTextInputFormatter(maxLength)],
          decoration: InputDecoration(hintText: hint),
          onSubmitted: (_) => onSubmitted?.call(),
        ),
      ],
    ),
  );
}

/// Keeps a button off until every field has something in it.
class _Filled extends StatelessWidget {
  const new({required this.controllers, required this.builder});

  final List<TextEditingController> controllers;
  final Widget Function(BuildContext context, {required bool filled}) builder;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge(controllers),
    builder: (context, _) => builder(
      context,
      filled: controllers.every((each) => each.text.trim().isNotEmpty),
    ),
  );
}

class _InviteForm extends StatefulWidget {
  const new({required this.invite, required this.state});

  final LeagueInvite invite;
  final LeagueState state;

  @override
  State<_InviteForm> createState() => _InviteFormState();
}

class _InviteFormState extends State<_InviteForm> {
  late final _name = TextEditingController(text: widget.state.lastName);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _join() {
    if (_name.text.trim().isEmpty) return;
    unawaited(context.read<LeagueCubit>().join(you: _name.text));
  }

  @override
  Widget build(BuildContext context) {
    final invite = widget.invite;
    return Column(
      key: const Key('league-invite'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PixelPanel(
          style: PixelBoxStyle.sage,
          child: Row(
            children: [
              const PixelIcon('medal', scale: 3),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'You’re invited to',
                      style: GameText.bodySmall.onPaperSoft,
                    ),
                    Text(invite.name, style: GameText.title.onPaper),
                    Text(
                      invite.members == 1
                          ? '1 member'
                          : '${invite.members} members',
                      style: GameText.bodySmall.onPaperSoft,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.m),
        _Field(
          key: const Key('league-your-name'),
          label: 'Your name on the board',
          hint: 'Dr. Lee, Sam, Night owl',
          controller: _name,
          maxLength: 20,
          onSubmitted: _join,
        ),
        _Filled(
          controllers: [_name],
          builder: (context, {required filled}) => PixelButton(
            key: const Key('league-join'),
            label: 'Join league',
            icon: 'check',
            expand: true,
            onPressed: filled && !widget.state.busy ? _join : null,
          ),
        ),
        const SizedBox(height: Space.s),
        PixelButton(
          key: const Key('league-invite-dismiss'),
          label: 'Not now',
          kind: PixelButtonKind.secondary,
          expand: true,
          onPressed: context.read<LeagueCubit>().dismissInvite,
        ),
      ],
    );
  }
}

class _CreateForm extends StatefulWidget {
  const new({
    required this.state,
    required this.onJoin,
    required this.onBack,
    required this.onCreated,
  });

  final LeagueState state;
  final VoidCallback onJoin;
  final VoidCallback? onBack;
  final VoidCallback onCreated;

  @override
  State<_CreateForm> createState() => _CreateFormState();
}

class _CreateFormState extends State<_CreateForm> {
  final _league = TextEditingController();
  late final _name = TextEditingController(text: widget.state.lastName);

  @override
  void dispose() {
    _league.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_league.text.trim().isEmpty || _name.text.trim().isEmpty) return;
    final made = await context.read<LeagueCubit>().create(
      name: _league.text,
      you: _name.text,
    );
    if (made && mounted) widget.onCreated();
  }

  @override
  Widget build(BuildContext context) => Column(
    key: const Key('league-create'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (widget.onBack == null) ...[
        Text(
          'Start a league for your team, then send them the link. '
          'Everyone plays the same daily case and the board ranks you by '
          'score: today, this week and all time.',
          style: GameText.body.onPaper,
        ),
        const SizedBox(height: Space.m),
      ],
      _Field(
        key: const Key('league-name'),
        label: 'League name',
        hint: 'Night float, 4 West, MS3s',
        controller: _league,
        maxLength: 32,
      ),
      _Field(
        key: const Key('league-your-name'),
        label: 'Your name on the board',
        hint: 'Dr. Lee, Sam, Night owl',
        controller: _name,
        maxLength: 20,
        onSubmitted: () => unawaited(_create()),
      ),
      _Filled(
        controllers: [_league, _name],
        builder: (context, {required filled}) => PixelButton(
          key: const Key('league-create-button'),
          label: 'Start league',
          icon: 'trophy',
          expand: true,
          onPressed: filled && !widget.state.busy
              ? () => unawaited(_create())
              : null,
        ),
      ),
      const SizedBox(height: Space.s),
      Row(
        children: [
          if (widget.onBack case final onBack?) ...[
            Expanded(
              child: PixelButton(
                key: const Key('league-back'),
                label: 'Back',
                kind: PixelButtonKind.secondary,
                expand: true,
                onPressed: onBack,
              ),
            ),
            const SizedBox(width: Space.s),
          ],
          Expanded(
            child: PixelButton(
              key: const Key('league-have-code'),
              label: 'I have a code',
              kind: PixelButtonKind.secondary,
              expand: true,
              onPressed: widget.onJoin,
            ),
          ),
        ],
      ),
    ],
  );
}

class _JoinForm extends StatefulWidget {
  const new({required this.state, required this.onBack});

  final LeagueState state;
  final VoidCallback onBack;

  @override
  State<_JoinForm> createState() => _JoinFormState();
}

class _JoinFormState extends State<_JoinForm> {
  final _code = TextEditingController();
  late final _name = TextEditingController(text: widget.state.lastName);

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    super.dispose();
  }

  /// Takes a pasted link as well as a bare code.
  String get _codeText {
    final text = _code.text.trim();
    return Uri.tryParse(text)?.queryParameters['league'] ?? text;
  }

  Future<void> _join() async {
    if (_codeText.isEmpty || _name.text.trim().isEmpty) return;
    final joined = await context.read<LeagueCubit>().join(
      code: _codeText,
      you: _name.text,
    );
    if (joined && mounted) widget.onBack();
  }

  @override
  Widget build(BuildContext context) => Column(
    key: const Key('league-join-form'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Field(
        key: const Key('league-code'),
        label: 'Invite code or link',
        hint: 'K7QM2X',
        controller: _code,
        maxLength: 200,
        upperCase: true,
      ),
      _Field(
        key: const Key('league-your-name'),
        label: 'Your name on the board',
        hint: 'Dr. Lee, Sam, Night owl',
        controller: _name,
        maxLength: 20,
        onSubmitted: () => unawaited(_join()),
      ),
      _Filled(
        controllers: [_code, _name],
        builder: (context, {required filled}) => PixelButton(
          key: const Key('league-join'),
          label: 'Join league',
          icon: 'check',
          expand: true,
          onPressed: filled && !widget.state.busy
              ? () => unawaited(_join())
              : null,
        ),
      ),
      const SizedBox(height: Space.s),
      PixelButton(
        key: const Key('league-back'),
        label: 'Back',
        kind: PixelButtonKind.secondary,
        expand: true,
        onPressed: widget.onBack,
      ),
    ],
  );
}

class _BoardView extends StatefulWidget {
  const new({
    required this.state,
    required this.onCreate,
    required this.onJoin,
  });

  final LeagueState state;
  final VoidCallback onCreate;
  final VoidCallback onJoin;

  @override
  State<_BoardView> createState() => _BoardViewState();
}

class _BoardViewState extends State<_BoardView> {
  bool _copied = false;
  bool _confirmLeave = false;
  Timer? _reset;

  @override
  void dispose() {
    _reset?.cancel();
    super.dispose();
  }

  void _later(VoidCallback undo) {
    _reset?.cancel();
    _reset = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(undo);
    });
  }

  Future<void> _copyInvite(League league) async {
    final cubit = context.read<LeagueCubit>();
    final link = cubit.inviteLink(league.code).toString();
    final outcome = await NativeShare.share(
      'Join my ${league.name} league on Call It: $link',
    );
    if (!mounted || outcome != ShareOutcome.copied) return;
    setState(() => _copied = true);
    _later(() => _copied = false);
  }

  void _leave(League league) {
    if (!_confirmLeave) {
      setState(() => _confirmLeave = true);
      _later(() => _confirmLeave = false);
      return;
    }
    _reset?.cancel();
    setState(() => _confirmLeave = false);
    unawaited(context.read<LeagueCubit>().leave(league.code));
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final league = state.selectedLeague;
    if (league == null) return const _Loading();
    final cubit = context.read<LeagueCubit>();
    return Column(
      key: const Key('league-board'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.leagues.length > 1) ...[
          Wrap(
            spacing: Space.xs,
            runSpacing: Space.xs,
            children: [
              for (final each in state.leagues)
                _LeagueTab(
                  league: each,
                  chosen: each.code == league.code,
                  onTap: () => unawaited(cubit.select(each.code)),
                ),
            ],
          ),
          const SizedBox(height: Space.m),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Text(
                league.name,
                key: const Key('league-title'),
                style: GameText.title.onPaper,
              ),
            ),
            Text(
              league.members == 1 ? '1 member' : '${league.members} members',
              style: GameText.bodySmall.onPaperSoft,
            ),
          ],
        ),
        const SizedBox(height: Space.s),
        PixelSegmented<LeaguePeriod>(
          segments: [
            for (final period in LeaguePeriod.values)
              PixelSegment(value: period, label: period.label),
          ],
          selected: state.period,
          onSelected: (period) => unawaited(cubit.choosePeriod(period)),
        ),
        const SizedBox(height: Space.s),
        if (state.board case final board? when board.code == league.code)
          _Board(board: board)
        else
          const _Loading(),
        const SizedBox(height: Space.m),
        PixelButton(
          key: const Key('league-invite-copy'),
          label: _copied ? 'Link copied' : 'Share invite link',
          icon: _copied ? 'check' : 'share',
          expand: true,
          onPressed: () => unawaited(_copyInvite(league)),
        ),
        const SizedBox(height: Space.xs),
        Text(
          'Code ${league.code} · you’re “${league.you}”',
          textAlign: TextAlign.center,
          style: GameText.bodySmall.onPaperSoft,
        ),
        const SizedBox(height: Space.m),
        Row(
          children: [
            Expanded(
              child: PixelButton(
                key: const Key('league-new'),
                label: 'New',
                kind: PixelButtonKind.secondary,
                compact: true,
                expand: true,
                onPressed: widget.onCreate,
              ),
            ),
            const SizedBox(width: Space.s),
            Expanded(
              child: PixelButton(
                key: const Key('league-have-code'),
                label: 'Join',
                kind: PixelButtonKind.secondary,
                compact: true,
                expand: true,
                onPressed: widget.onJoin,
              ),
            ),
            const SizedBox(width: Space.s),
            Expanded(
              child: PixelButton(
                key: const Key('league-leave'),
                label: _confirmLeave ? 'Sure?' : 'Leave',
                kind: PixelButtonKind.secondary,
                compact: true,
                expand: true,
                onPressed: state.busy ? null : () => _leave(league),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _LeagueTab extends StatelessWidget {
  const new({required this.league, required this.chosen, required this.onTap});

  final League league;
  final bool chosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: chosen,
    label: league.name,
    excludeSemantics: true,
    child: PixelPressable(
      key: Key('league-tab-${league.code}'),
      onTap: chosen ? null : onTap,
      builder: (context, {required pressed}) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: PixelPanel(
          style: chosen ? PixelBoxStyle.wood : PixelBoxStyle.paperInset,
          padding: const EdgeInsets.symmetric(
            horizontal: Space.m,
            vertical: Space.s,
          ),
          child: Text(
            league.name,
            style: GameText.bodySmall.copyWith(
              color: chosen ? Palette.paper : Palette.ink,
            ),
          ),
        ),
      ),
    ),
  );
}

class _Board extends StatelessWidget {
  const new({required this.board});

  final LeagueBoard board;

  @override
  Widget build(BuildContext context) => PixelPanel(
    style: PixelBoxStyle.paperInset,
    padding: const EdgeInsets.symmetric(
      vertical: Space.xs,
      horizontal: Space.s,
    ),
    child: Column(
      key: const Key('league-rows'),
      children: [
        for (final row in board.rows)
          _BoardLine(row: row, period: board.period),
      ],
    ),
  );
}

class _BoardLine extends StatelessWidget {
  const new({required this.row, required this.period});

  final BoardRow row;
  final LeaguePeriod period;

  String get _detail {
    if (row.played == 0) {
      return period == LeaguePeriod.day ? 'Not in yet' : 'No cases yet';
    }
    if (period == LeaguePeriod.day) {
      return row.solved == 1 ? 'Solved' : 'Transferred';
    }
    return '${row.solved}/${row.played} solved';
  }

  @override
  Widget build(BuildContext context) {
    final line = Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.xs),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Text('${row.rank}', style: GameText.number.onPaperSoft),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.you ? '${row.name} (you)' : row.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GameText.body.onPaper,
                ),
                Text(_detail, style: GameText.bodySmall.onPaperSoft),
              ],
            ),
          ),
          Text(
            row.played == 0 ? '-' : '${row.score}',
            style: GameText.number.onPaper,
          ),
        ],
      ),
    );
    if (!row.you) return line;
    return ColoredBox(color: Palette.amberLight, child: line);
  }
}
