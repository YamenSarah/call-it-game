import 'dart:ui';

import 'package:app/office/components/prop_hotspot.dart';
import 'package:app/office/models/office_prop.dart';
import 'package:app/office/office_game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group(OfficeGame, () {
    final opened = <OfficeProp>[];
    setUp(opened.clear);

    testWithGame<OfficeGame>(
      'has a hotspot for every prop',
      () => OfficeGame(onPropOpened: opened.add),
      (game) async {
        await game.ready();
        final hotspots = game.world.children.whereType<PropHotspot>();

        expect(hotspots.map((h) => h.prop), OfficeProp.values);
      },
    );

    testWithGame<OfficeGame>(
      'walks the intern to a tapped prop, then opens it',
      () => OfficeGame(onPropOpened: opened.add),
      (game) async {
        await game.ready();
        game
          ..propTapped(OfficeProp.door)
          ..update(0.1);
        expect(game.intern.isWalking, isTrue);
        expect(opened, isEmpty);

        for (var i = 0; i < 30; i++) {
          game.update(0.1);
        }
        final stand = OfficeProp.door.standPoint;
        expect(game.intern.position.x, stand.dx);
        expect(game.intern.position.y, stand.dy);
        expect(opened, [OfficeProp.door]);
      },
    );

    testWithGame<OfficeGame>(
      'a second tap replaces the first walk',
      () => OfficeGame(onPropOpened: opened.add),
      (game) async {
        await game.ready();
        game
          ..propTapped(OfficeProp.door)
          ..propTapped(OfficeProp.caseFile);
        for (var i = 0; i < 30; i++) {
          game.update(0.1);
        }

        expect(opened, [OfficeProp.caseFile]);
      },
    );
  });

  group(OfficeProp, () {
    const canvas = Rect.fromLTWH(
      0,
      0,
      OfficeGame.logicalWidth,
      OfficeGame.logicalHeight,
    );

    test('hit boxes and stand points sit on the office canvas', () {
      for (final prop in OfficeProp.values) {
        expect(canvas.contains(prop.hitBox.topLeft), isTrue, reason: prop.name);
        expect(
          canvas.contains(prop.hitBox.bottomRight),
          isTrue,
          reason: prop.name,
        );
        expect(canvas.contains(prop.standPoint), isTrue, reason: prop.name);
      }
    });

    test('hit boxes do not overlap, so every tap means one prop', () {
      for (final a in OfficeProp.values) {
        for (final b in OfficeProp.values.where((p) => p.index > a.index)) {
          expect(
            a.hitBox.overlaps(b.hitBox),
            isFalse,
            reason: '${a.name} / ${b.name}',
          );
        }
      }
    });
  });
}
