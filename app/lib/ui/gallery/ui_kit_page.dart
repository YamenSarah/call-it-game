import 'package:app/ui/text_styles.dart';
import 'package:app/ui/tokens.dart';
import 'package:app/ui/widgets/body_map.dart';
import 'package:app/ui/widgets/game_logo.dart';
import 'package:app/ui/widgets/meters.dart';
import 'package:app/ui/widgets/order_option.dart';
import 'package:app/ui/widgets/order_tile.dart';
import 'package:app/ui/widgets/pixel_box.dart';
import 'package:app/ui/widgets/pixel_button.dart';
import 'package:app/ui/widgets/pixel_chip.dart';
import 'package:app/ui/widgets/pixel_icon.dart';
import 'package:app/ui/widgets/pixel_segmented.dart';
import 'package:app/ui/widgets/pixel_tab_bar.dart';
import 'package:app/ui/widgets/pixel_toggle.dart';
import 'package:app/ui/widgets/pulse_line.dart';
import 'package:material_ui/material_ui.dart';

/// Every piece of the UI kit on one page (docs/ui-kit.md). It is the kit's
/// golden test, and the place to look before building a new screen: if a
/// screen needs something that is not here, add it to the kit first.
class UiKitPage extends StatelessWidget {
  const new({super.key});

  /// The icons in `assets/images/icons/` made for the UI (the rest are
  /// bedside symptom and card icons).
  static const List<String> icons = [
    ...['heart_full', 'token', 'flame', 'trophy', 'medal', 'star', 'stats'],
    ...['chart', 'clipboard', 'book', 'calendar', 'clock', 'alarm', 'gear'],
    ...['home', 'lock', 'check', 'cross', 'search', 'share', 'idea'],
    ...['medical_cross', 'card_back', 'coffee', 'pager', 'monitor', 'zzz'],
    ...['dots', 'exclaim', 'sweat', 'sandwich', 'watering_can', 'moon'],
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
          child: ListView(
            padding: const EdgeInsets.all(Space.l),
            children: [
              const Center(child: GameLogo(size: 40, animate: false)),
              const _Heading('Type'),
              Text('Title: Sharp call', style: GameText.title.onNight),
              Text('Heading: Teaching pearl', style: GameText.heading.onNight),
              Text('LABEL: TODAY’S CASE', style: GameText.label.onNightSoft),
              Text(
                'Body large: 62-year-old man with chest pain',
                style: GameText.bodyLarge.onNight,
              ),
              Text(
                'Body: clinical text is never in the pixel font.',
                style: GameText.body.onNight,
              ),
              const _Heading('Buttons'),
              PixelButton(label: 'Primary', expand: true, onPressed: () {}),
              const SizedBox(height: Space.s),
              Row(
                children: [
                  Expanded(
                    child: PixelButton(
                      label: 'Secondary',
                      kind: PixelButtonKind.secondary,
                      expand: true,
                      onPressed: () {},
                    ),
                  ),
                  const SizedBox(width: Space.s),
                  Expanded(
                    child: PixelButton(
                      label: 'Quiet',
                      kind: PixelButtonKind.quiet,
                      expand: true,
                      onPressed: () {},
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Space.s),
              Row(
                children: [
                  PixelButton(label: 'Share', icon: 'share', onPressed: () {}),
                  const SizedBox(width: Space.s),
                  const PixelButton(label: 'Disabled', onPressed: null),
                  const SizedBox(width: Space.s),
                  PixelIconButton(
                    icon: Icons.arrow_back,
                    tooltip: 'Back',
                    onPressed: () {},
                  ),
                ],
              ),
              const _Heading('Panels'),
              PixelPanel(
                child: Text(
                  'Paper: charts, cards, sheets.',
                  style: GameText.body.onPaper,
                ),
              ),
              const SizedBox(height: Space.s),
              Row(
                children: [
                  for (final (name, style) in const [
                    ('Sage', PixelBoxStyle.sage),
                    ('Warning', PixelBoxStyle.warning),
                    ('Danger', PixelBoxStyle.danger),
                  ])
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: Space.xs),
                        child: PixelPanel(
                          style: style,
                          padding: const EdgeInsets.all(Space.s),
                          child: Text(name, style: GameText.label.onPaper),
                        ),
                      ),
                    ),
                  Expanded(
                    child: PixelPanel(
                      style: PixelBoxStyle.night,
                      padding: const EdgeInsets.all(Space.s),
                      child: Text('Night', style: GameText.label.onNight),
                    ),
                  ),
                ],
              ),
              const _Heading('Chips and meters'),
              const Wrap(
                spacing: Space.s,
                runSpacing: Space.s,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  PixelChip(label: 'HR', value: '104'),
                  PixelChip(label: 'New', style: PixelBoxStyle.warning),
                  PixelChip(
                    label: 'Streak',
                    value: '5',
                    icon: 'flame',
                    style: PixelBoxStyle.night,
                    onNight: true,
                  ),
                  HeartMeter(hearts: 2, max: 3),
                  TokenMeter(tokens: 3),
                  ClockMeter(minutes: 42),
                  PulseLine(width: 72, animate: false),
                ],
              ),
              const SizedBox(height: Space.s),
              const XpMeter(progress: 0.64, caption: '360 XP to Intern'),
              const _Heading('Orders'),
              const OrderOption(
                label: 'Troponin',
                minutes: 3,
                status: OrderStatus.open,
              ),
              const SizedBox(height: Space.xs),
              const OrderOption(
                label: 'Blood count',
                minutes: 3,
                status: OrderStatus.selected,
              ),
              const SizedBox(height: Space.xs),
              const OrderOption(
                label: 'Lipase',
                minutes: 3,
                status: OrderStatus.ordered,
                result: 'Lipase 2,450 U/L (normal under 60).',
              ),
              const SizedBox(height: Space.xs),
              const OrderOption(
                label: 'CT abdomen',
                minutes: 12,
                status: OrderStatus.tooLong,
              ),
              const SizedBox(height: Space.s),
              const Row(
                children: [
                  Expanded(
                    child: OrderTile(
                      label: 'Chest X-ray',
                      minutes: 6,
                      status: OrderStatus.open,
                      icon: 'lungs',
                    ),
                  ),
                  SizedBox(width: Space.s),
                  Expanded(
                    child: OrderTile(
                      label: 'CT head',
                      minutes: 12,
                      status: OrderStatus.ordered,
                      icon: 'brain',
                    ),
                  ),
                  SizedBox(width: Space.s),
                  Expanded(
                    child: OrderTile(
                      label: 'MRI spine',
                      minutes: 12,
                      status: OrderStatus.tooLong,
                      icon: 'bone',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Space.s),
              PixelPanel(
                child: Center(
                  child: BodyMap(
                    height: 160,
                    statusOf: (zone) => switch (zone) {
                      BodyZone.abdomen => OrderStatus.ordered,
                      BodyZone.limbs => OrderStatus.tooLong,
                      _ => OrderStatus.open,
                    },
                    onTap: (_) {},
                  ),
                ),
              ),
              const _Heading('Toggle'),
              PixelPanel(
                child: Column(
                  children: [
                    PixelToggle(
                      label: 'Reduced motion',
                      help: 'On',
                      value: true,
                      onChanged: (_) {},
                    ),
                    PixelToggle(
                      label: 'Reduced motion',
                      help: 'Off',
                      value: false,
                      onChanged: (_) {},
                    ),
                  ],
                ),
              ),
              const _Heading('Segmented'),
              PixelSegmented<String>(
                segments: const [
                  PixelSegment(value: 'day', label: 'Today'),
                  PixelSegment(value: 'week', label: 'This week'),
                  PixelSegment(value: 'all', label: 'All time'),
                ],
                selected: 'week',
                onSelected: (_) {},
              ),
              const _Heading('Tab bar'),
              PixelTabBar(
                tabs: const [
                  PixelTab(id: 'league', label: 'League', icon: 'trophy'),
                  PixelTab(id: 'stats', label: 'Stats', icon: 'stats'),
                  PixelTab(id: 'help', label: 'How to', icon: 'book'),
                  PixelTab(id: 'settings', label: 'Settings', icon: 'gear'),
                ],
                onSelected: (_) {},
              ),
              const _Heading('Icons'),
              PixelPanel(
                child: Wrap(
                  spacing: Space.s,
                  runSpacing: Space.s,
                  children: [for (final icon in icons) PixelIcon(icon)],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Heading extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Space.l, bottom: Space.s),
    child: Text(text.toUpperCase(), style: GameText.label.onNightSoft),
  );
}
