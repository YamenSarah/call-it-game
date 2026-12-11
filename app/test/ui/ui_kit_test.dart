@Tags(['golden'])
library;

import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/ui/gallery/ui_kit_page.dart';
import 'package:app/ui/widgets/body_map.dart';
import 'package:app/ui/widgets/order_option.dart';
import 'package:app/ui/widgets/pixel_button.dart';
import 'package:app/ui/widgets/pixel_tab_bar.dart';
import 'package:app/ui/widgets/pixel_toggle.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

/// The whole UI kit on one tall page. Look at this golden when changing
/// the kit. Update with: flutter test --tags golden --update-goldens
void main() {
  testWidgets('UI kit gallery', (tester) async {
    tester.view
      ..physicalSize = const Size(393, 1400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final bloc = CaseBloc(repository: FakeCaseRepository());
    addTearDown(bloc.close);

    await tester.pumpWithBloc(const UiKitPage(), bloc: bloc, images: true);
    await tester.pump();

    await expectLater(
      find.byType(UiKitPage),
      matchesGoldenFile('goldens/ui_kit.png'),
    );
  });

  testWidgets('every kit icon is bundled', (tester) async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final assets = manifest.listAssets();
    for (final icon in UiKitPage.icons) {
      expect(assets, contains('assets/images/icons/$icon.png'));
    }
  });

  testWidgets('tabs, toggles and icon buttons work from the keyboard', (
    tester,
  ) async {
    final pressed = <String>[];
    final bloc = CaseBloc(repository: FakeCaseRepository());
    addTearDown(bloc.close);
    await tester.pumpWithBloc(
      Scaffold(
        body: Column(
          children: [
            PixelIconButton(
              icon: Icons.close,
              tooltip: 'Close',
              onPressed: () => pressed.add('close'),
            ),
            PixelToggle(
              label: 'Reduced motion',
              value: false,
              onChanged: (value) => pressed.add('toggle $value'),
            ),
            PixelTabBar(
              tabs: const [
                PixelTab(id: 'stats', label: 'Stats', icon: 'stats'),
                PixelTab(id: 'help', label: 'How to', icon: 'book'),
              ],
              onSelected: (tab) => pressed.add(tab.id),
            ),
          ],
        ),
      ),
      bloc: bloc,
    );

    for (final key in [
      LogicalKeyboardKey.enter,
      LogicalKeyboardKey.space,
      LogicalKeyboardKey.enter,
      LogicalKeyboardKey.space,
    ]) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(key);
      await tester.pump();
    }
    expect(pressed, ['close', 'toggle true', 'stats', 'help']);
  });

  group(PixelButton, () {
    testWidgets('taps, and does nothing when disabled', (tester) async {
      var taps = 0;
      final bloc = CaseBloc(repository: FakeCaseRepository());
      addTearDown(bloc.close);
      await tester.pumpWithBloc(
        Scaffold(
          body: Column(
            children: [
              PixelButton(
                key: const Key('on'),
                label: 'Go',
                onPressed: () => taps++,
              ),
              const PixelButton(key: Key('off'), label: 'No', onPressed: null),
            ],
          ),
        ),
        bloc: bloc,
      );

      await tester.tap(find.byKey(const Key('on')));
      await tester.tap(find.byKey(const Key('off')));
      expect(taps, 1);

      // Keyboard: focus and press Enter.
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(taps, 2);
    });
  });
  group(BodyMap, () {
    test('every zone has pixels, and each tag points at its own part', () {
      for (final MapEntry(key: zone, value: (_, _, (x, y)))
          in BodyMap.tags.entries) {
        expect(BodyMap.zoneAt(x, y), zone, reason: zone.name);
      }
      expect(BodyMap.zoneAt(0, 0), isNull);
    });

    testWidgets('tap the figure or a tag; done parts do nothing', (
      tester,
    ) async {
      final taps = <BodyZone>[];
      final bloc = CaseBloc(repository: FakeCaseRepository());
      addTearDown(bloc.close);
      await tester.pumpWithBloc(
        Scaffold(
          body: Center(
            child: BodyMap(
              key: const Key('map'),
              statusOf: (zone) => zone == BodyZone.heart
                  ? OrderStatus.ordered
                  : OrderStatus.open,
              onTap: taps.add,
            ),
          ),
        ),
        bloc: bloc,
      );
      final image = find.descendant(
        of: find.byKey(const Key('map')),
        matching: find.image(const AssetImage(BodyMap.asset)),
      );
      final topLeft = tester.getTopLeft(image);
      // Art pixel (24, 8) is the head, (28, 31) the heart.
      await tester.tapAt(topLeft + const Offset(24 * 2 + 1, 8 * 2 + 1));
      await tester.tapAt(topLeft + const Offset(28 * 2 + 1, 31 * 2 + 1));
      await tester.tap(find.byKey(const Key('body-limbs')));
      await tester.tap(find.byKey(const Key('body-heart')));
      expect(taps, [BodyZone.head, BodyZone.limbs]);
    });
  });
}
