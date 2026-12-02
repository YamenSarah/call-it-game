import 'package:app/office/components/office_floor.dart';
import 'package:app/office/components/office_piece_sprite.dart';
import 'package:app/office/models/office_grid.dart';
import 'package:app/office/models/office_layout.dart';
import 'package:app/office/models/office_prop.dart';
import 'package:app/office/office_game.dart';
import 'package:flame/components.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group(OfficeGame, () {
    final opened = <OfficeProp>[];
    setUp(opened.clear);

    testWithGame<OfficeGame>(
      'builds the room from a tile floor and separate pieces',
      () => OfficeGame(onPropOpened: opened.add),
      (game) async {
        await game.ready();
        final floor = game.world.children.whereType<OfficeFloor>().single;
        final pieces = game.world.children.whereType<OfficePieceSprite>();

        expect(floor.tileCount, OfficeGrid.cols * OfficeGrid.rows);
        expect(pieces, hasLength(OfficeLayout.pieces.length));
        expect(
          pieces.map((p) => p.piece.prop).whereType<OfficeProp>(),
          unorderedEquals(OfficeProp.values),
        );
      },
    );

    testWithGame<OfficeGame>(
      'sorts the intern by depth as they walk past the desk',
      () => OfficeGame(onPropOpened: opened.add),
      (game) async {
        await game.ready();
        final desk = game.world.children
            .whereType<OfficePieceSprite>()
            .singleWhere((p) => p.piece.name == 'desk');

        // At home, in front of the desk.
        expect(game.intern.priority, greaterThan(desk.priority));

        // Behind the desk, between it and the wall.
        final behind = OfficeGrid.tileCenter(1, 1);
        game.intern.walkTo(Vector2(behind.dx, behind.dy), () {});
        for (var i = 0; i < 30; i++) {
          game.update(0.1);
        }
        expect(game.intern.priority, lessThan(desk.priority));
        expect(
          game.world.children.toList().indexOf(game.intern),
          lessThan(game.world.children.toList().indexOf(desk)),
        );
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
        final stand = OfficeGrid.tileCenter(
          OfficeProp.door.standCol,
          OfficeProp.door.standRow,
        );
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

  group(OfficeLayout, () {
    test('every piece sits on the office canvas', () {
      const canvas = Rect.fromLTWH(0, 0, OfficeGrid.width, OfficeGrid.height);
      for (final piece in OfficeLayout.pieces) {
        // A rough size is enough to catch a piece placed off the room.
        final topLeft = piece.topLeft(const Size(30, 40));
        expect(canvas.contains(topLeft), isTrue, reason: piece.name);
      }
    });

    test('wall pieces sit at even distances so they follow the wall', () {
      for (final piece in OfficeLayout.pieces) {
        if (piece.mount != Mount.leftWall && piece.mount != Mount.rightWall) {
          continue;
        }
        final topLeft = piece.topLeft(const Size(40, 60));
        expect(topLeft.dx, topLeft.dx.roundToDouble(), reason: piece.name);
      }
    });

    test('every prop has a stand tile on the floor', () {
      for (final prop in OfficeProp.values) {
        expect(prop.standCol, inInclusiveRange(0, OfficeGrid.cols - 1));
        expect(prop.standRow, inInclusiveRange(0, OfficeGrid.rows - 1));
      }
    });
  });
}
