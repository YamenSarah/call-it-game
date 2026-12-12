import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/models/case_models.dart';
import 'package:app/daily_case/view/widgets/card_art.dart';
import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/body_map.dart';
import 'package:app/ui/widgets/meters.dart';
import 'package:app/ui/widgets/order_option.dart';
import 'package:app/ui/widgets/order_tile.dart';
import 'package:app/ui/widgets/pixel_box.dart';
import 'package:app/ui/widgets/pixel_button.dart';
import 'package:app/ui/widgets/pixel_sheet.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// The order sheet behind one workup card in a pick-mode case. Each card
/// has its own way to order: questions as a chat, the exam on a body map,
/// labs on an order slip, scans and bedside tests as tiles. Every order
/// costs minutes; the server sends back the results.
class OrderSheet extends StatefulWidget {
  const new({required this.card, super.key});

  final CardType card;

  /// Opens the sheet for [card] over the case page.
  static Future<void> show(BuildContext context, WorkupCard card) {
    final bloc = context.read<CaseBloc>();
    return PixelSheet.show<void>(
      context,
      title: card.label,
      icon: card.type.icon,
      builder: (_) => BlocProvider.value(
        value: bloc,
        child: OrderSheet(card: card.type),
      ),
    );
  }

  /// One line under the clock, per card.
  static String hint(CardType card) => switch (card) {
    CardType.history => 'Ask the patient. Each question takes 2 minutes.',
    CardType.exam => 'Tap a part of the body to examine it.',
    CardType.labs => 'Tick the tests you want, then send them to the lab.',
    CardType.imaging => 'Pick the scans you want, then order them.',
    CardType.test => 'Tap a bedside test to do it now.',
  };

  /// A pixel icon for a scan or bedside test tile.
  static String tileIcon(MenuItem item) => switch (item.id) {
    'imaging.cxr' || 'imaging.ct_chest' || 'test.peak_flow' => 'lungs',
    'imaging.ct_head' ||
    'imaging.cta_head' ||
    'imaging.mri_brain' ||
    'test.lumbar_puncture' => 'brain',
    'imaging.ct_abdomen' ||
    'imaging.us_abdomen' ||
    'imaging.us_pelvis' => 'stomach',
    'imaging.echo' || 'imaging.ct_aorta' || 'test.orthostatic' => 'heart',
    'imaging.ct_neck' || 'imaging.us_arteries' || 'test.swab' => 'throat',
    'imaging.us_lump' => 'search',
    'imaging.xray_limb' ||
    'imaging.us_legs' ||
    'imaging.mri_spine' ||
    'test.joint_aspirate' => 'bone',
    'test.glucose' || 'test.co_oximetry' => 'blood',
    'test.urine_dip' => 'kidney',
    'test.urine_hcg' => 'test_tube',
    'test.tonometry' => 'eye',
    'test.dix_hallpike' => 'dizzy',
    'test.otoscopy' || 'test.blood_film' => 'search',
    _ => item.card.icon,
  };

  @override
  State<OrderSheet> createState() => _OrderSheetState();
}

class _OrderSheetState extends State<OrderSheet> {
  /// Labs and scans picked for the next order.
  final Set<String> _selected = {};

  void _order(List<String> items) {
    context.read<CaseBloc>().add(ItemsOrdered(items));
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<CaseBloc, CaseState>(
    // Picks stay ticked until the server takes them, so a failed order
    // can be sent again.
    listenWhen: (before, after) => after.orders.length > before.orders.length,
    listener: (context, state) =>
        setState(() => _selected.removeWhere(state.isOrdered)),
    builder: (context, state) {
      final caseView = state.caseView!;
      final menu = caseView.menuFor(widget.card);
      final canOrder = state.status == CaseStatus.playing && !state.ordering;
      final selectedMinutes = menu
          .where((item) => _selected.contains(item.id))
          .fold(0, (sum, item) => sum + item.minutes);

      OrderStatus statusOf(MenuItem item) {
        if (state.isOrdered(item.id)) return OrderStatus.ordered;
        if (_selected.contains(item.id)) return OrderStatus.selected;
        // A pick has to fit next to what is already picked.
        return item.minutes + selectedMinutes > state.minutesLeft
            ? OrderStatus.tooLong
            : OrderStatus.open;
      }

      VoidCallback? orderNow(MenuItem item) =>
          canOrder && statusOf(item) == OrderStatus.open
          ? () => _order([item.id])
          : null;

      VoidCallback? toggle(MenuItem item) {
        final status = statusOf(item);
        if (!canOrder ||
            status == OrderStatus.ordered ||
            status == OrderStatus.tooLong) {
          return null;
        }
        return () => setState(() {
          if (!_selected.remove(item.id)) _selected.add(item.id);
        });
      }

      final body = switch (widget.card) {
        CardType.history => _HistoryOrders(
          menu: menu,
          state: state,
          statusOf: statusOf,
          onTap: orderNow,
        ),
        CardType.exam => _ExamOrders(
          menu: menu,
          state: state,
          statusOf: statusOf,
          onTap: orderNow,
        ),
        CardType.labs => _LabOrders(
          menu: menu,
          state: state,
          statusOf: statusOf,
          onTap: toggle,
        ),
        CardType.imaging || CardType.test => _TileOrders(
          card: widget.card,
          menu: menu,
          state: state,
          statusOf: statusOf,
          onTap: widget.card == CardType.test ? orderNow : toggle,
        ),
      };
      final batch =
          widget.card == CardType.labs || widget.card == CardType.imaging;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          _Clock(state: state),
          const SizedBox(height: Space.s),
          Text(
            OrderSheet.hint(widget.card),
            key: const Key('order-hint'),
            style: GameText.bodySmall.onPaperSoft,
          ),
          if (state.orderFailed)
            Padding(
              padding: const EdgeInsets.only(top: Space.s),
              child: Text(
                "That order didn't go through. Try again.",
                key: const Key('order-failed'),
                style: GameText.bodySmall.copyWith(color: Palette.redDeep),
              ),
            ),
          const SizedBox(height: Space.m),
          body,
          if (batch) ...[
            const SizedBox(height: Space.m),
            PixelButton(
              key: const Key('order-send'),
              expand: true,
              icon: widget.card.icon,
              label: _selected.isEmpty
                  ? (widget.card == CardType.labs
                        ? 'Tick tests to send'
                        : 'Pick scans to order')
                  : '${widget.card == CardType.labs ? 'Send to lab' : 'Order'}'
                        ' · $selectedMinutes min',
              onPressed: canOrder && _selected.isNotEmpty
                  ? () => _order(_selected.toList())
                  : null,
            ),
          ],
        ],
      );
    },
  );
}

/// Minutes used out of the budget, as a bar.
class _Clock extends StatelessWidget {
  const new({required this.state});

  final CaseState state;

  @override
  Widget build(BuildContext context) {
    final budget = state.caseView?.budget ?? 0;
    return Row(
      children: [
        Expanded(
          child: XpMeter(
            key: const Key('order-clock'),
            progress: budget == 0 ? 1 : state.minutesUsed / budget,
            caption: '${state.minutesLeft} of $budget minutes left',
          ),
        ),
      ],
    );
  }
}

typedef _StatusOf = OrderStatus Function(MenuItem item);
typedef _TapOf = VoidCallback? Function(MenuItem item);

/// Questions as a conversation: asked ones show the patient's answer.
class _HistoryOrders extends StatelessWidget {
  const new({
    required this.menu,
    required this.state,
    required this.statusOf,
    required this.onTap,
  });

  final List<MenuItem> menu;
  final CaseState state;
  final _StatusOf statusOf;
  final _TapOf onTap;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final item in menu)
        Padding(
          padding: const EdgeInsets.only(bottom: Space.s),
          child: switch (_resultOf(state, item)) {
            final answer? => _Answer(
              key: Key('order-${item.id}'),
              question: item.label,
              answer: answer,
            ),
            null => OrderOption(
              key: Key('order-${item.id}'),
              icon: 'speech',
              label: item.label,
              minutes: item.minutes,
              status: statusOf(item),
              onTap: onTap(item),
            ),
          },
        ),
    ],
  );
}

class _Answer extends StatelessWidget {
  const new({required this.question, required this.answer, super.key});

  final String question;
  final String answer;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$question: $answer',
    excludeSemantics: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(question.toUpperCase(), style: GameText.label.onPaperSoft),
        const SizedBox(height: 2),
        Padding(
          padding: const EdgeInsets.only(right: Space.xl),
          child: PixelPanel(
            style: PixelBoxStyle.sage,
            padding: const EdgeInsets.symmetric(
              horizontal: Space.m,
              vertical: Space.s,
            ),
            child: Text('“$answer”', style: GameText.body.onPaper),
          ),
        ),
      ],
    ),
  );
}

/// The body map for the regional exam, then the whole-patient checks
/// (general look, skin, neuro), then what each exam found.
class _ExamOrders extends StatelessWidget {
  const new({
    required this.menu,
    required this.state,
    required this.statusOf,
    required this.onTap,
  });

  final List<MenuItem> menu;
  final CaseState state;
  final _StatusOf statusOf;
  final _TapOf onTap;

  static String itemOf(BodyZone zone) => 'exam.${zone.name}';

  @override
  Widget build(BuildContext context) {
    MenuItem? itemFor(BodyZone zone) =>
        menu.where((item) => item.id == itemOf(zone)).firstOrNull;
    final mapped = {for (final zone in BodyZone.values) itemOf(zone)};
    final others = menu.where((item) => !mapped.contains(item.id));
    final found = state.ordersFor(CardType.exam);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: BodyMap(
            key: const Key('body-map'),
            statusOf: (zone) => switch (itemFor(zone)) {
              final item? => statusOf(item),
              null => OrderStatus.tooLong,
            },
            onTap: (zone) {
              if (itemFor(zone) case final item?) onTap(item)?.call();
            },
          ),
        ),
        const SizedBox(height: Space.m),
        for (final item in others)
          if (!state.isOrdered(item.id))
            Padding(
              padding: const EdgeInsets.only(bottom: Space.s),
              child: OrderOption(
                key: Key('order-${item.id}'),
                icon: 'stethoscope',
                label: item.label,
                minutes: item.minutes,
                status: statusOf(item),
                onTap: onTap(item),
              ),
            ),
        for (final order in found)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.s),
            child: _Report(order: order),
          ),
      ],
    );
  }
}

/// The lab order slip: tick tests; sent ones show their values.
class _LabOrders extends StatelessWidget {
  const new({
    required this.menu,
    required this.state,
    required this.statusOf,
    required this.onTap,
  });

  final List<MenuItem> menu;
  final CaseState state;
  final _StatusOf statusOf;
  final _TapOf onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in menu)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.xs),
            child: OrderOption(
              key: Key('order-${item.id}'),
              label: item.label,
              minutes: item.minutes,
              status: statusOf(item),
              result: _resultOf(state, item),
              onTap: onTap(item),
            ),
          ),
      ],
    );
  }
}

/// Scans and bedside tests as tiles, three to a row, with their reports
/// under them.
class _TileOrders extends StatelessWidget {
  const new({
    required this.card,
    required this.menu,
    required this.state,
    required this.statusOf,
    required this.onTap,
  });

  final CardType card;
  final List<MenuItem> menu;
  final CaseState state;
  final _StatusOf statusOf;
  final _TapOf onTap;

  @override
  Widget build(BuildContext context) {
    final reports = state.ordersFor(card);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            const gap = Space.s;
            const columns = 3;
            final width =
                (constraints.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final item in menu)
                  SizedBox(
                    width: width,
                    child: OrderTile(
                      key: Key('order-${item.id}'),
                      icon: OrderSheet.tileIcon(item),
                      label: item.label,
                      minutes: item.minutes,
                      status: statusOf(item),
                      onTap: onTap(item),
                    ),
                  ),
              ],
            );
          },
        ),
        for (final order in reports)
          Padding(
            padding: const EdgeInsets.only(top: Space.s),
            child: _Report(order: order),
          ),
      ],
    );
  }
}

/// One result, as a small report card.
class _Report extends StatelessWidget {
  const new({required this.order});

  final OrderResult order;

  @override
  Widget build(BuildContext context) => PixelPanel(
    key: Key('report-${order.item}'),
    style: PixelBoxStyle.paperInset,
    padding: const EdgeInsets.all(Space.s),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(order.label.toUpperCase(), style: GameText.label.onPaperSoft),
        const SizedBox(height: 2),
        Text(order.result, style: GameText.body.onPaper),
      ],
    ),
  );
}

String? _resultOf(CaseState state, MenuItem item) =>
    state.orders.where((order) => order.item == item.id).firstOrNull?.result;
