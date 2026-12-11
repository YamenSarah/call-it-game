import 'dart:ui';

import 'package:app/avatar/models/doctor.dart';
import 'package:app/office/models/character_sheet.dart';
import 'package:app/office/models/facing.dart';
import 'package:app/office/models/idle_activity.dart';
import 'package:app/office/models/intro_scenario.dart';
import 'package:app/office/models/iso_depth.dart';
import 'package:app/office/models/office_grid.dart';
import 'package:app/office/models/office_map.dart';
import 'package:app/office/models/office_spot.dart';
import 'package:app/office/models/scene_script.dart';
import 'package:app/office/models/tile.dart';
import 'package:app/office/office_game.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Every script the office can play, by name.
  final scripts = <String, List<SceneStep>>{
    for (final scenario in IntroScenario.values)
      'intro ${scenario.name}': scenario.script,
    for (final activity in IdleActivity.values)
      'idle ${activity.name}': activity.steps,
  };

  late OfficeMap map;
  setUpAll(() async {
    map = OfficeMap.fromTiled(
      await loadJsonAsset('assets/${OfficeGame.mapPath}'),
    );
  });
  Tile at(OfficeSpot spot) => map.spot(spot).tile;
  MapPiece piece(String name) => map.pieces.firstWhere((p) => p.name == name);

  group(OfficeMap, () {
    test('the walls image sits at the canvas corner', () async {
      // The game draws the walls at (0, 0); the rig reads this offset.
      final json = await loadJsonAsset('assets/${OfficeGame.mapPath}');
      final layers = (json['layers'] as List).cast<Map<String, dynamic>>();
      final walls = layers.firstWhere((layer) => layer['name'] == 'walls');
      final properties = {
        for (final property
            in (json['properties'] as List).cast<Map<String, dynamic>>())
          property['name']: property['value'],
      };
      expect(walls['offsetx'], -(properties['canvasOffsetX'] as num));
      expect(walls['offsety'], -(properties['canvasOffsetY'] as num));
    });

    test('the Tiled map matches the scene grid', () {
      expect(map.cols, OfficeGrid.cols);
      expect(map.rows, OfficeGrid.rows);
      expect(
        map.tileSize,
        const Size(OfficeGrid.tileWidth, OfficeGrid.tileHeight),
      );
      expect(map.canvasSize, const Size(OfficeGrid.width, OfficeGrid.height));
      expect(map.origin, OfficeGrid.origin);
      expect(map.floor, hasLength(OfficeGrid.cols * OfficeGrid.rows));
    });

    test('every piece sits on the canvas and has an office image', () {
      const canvas = Rect.fromLTWH(0, 0, OfficeGrid.width, OfficeGrid.height);
      for (final piece in map.pieces) {
        expect(canvas.contains(piece.bottomCenter), isTrue, reason: piece.name);
        expect(piece.image, startsWith('office/'), reason: piece.name);
        if (piece.kind != PieceKind.wall) {
          expect(piece.box, isNotNull, reason: piece.name);
        }
      }
      expect(map.wallsImage, 'office/walls.png');
    });

    test('furniture blocks its tiles and the middle stays free', () {
      final desk = piece('desk').box!;
      for (var col = desk.c0.toInt(); col < desk.c1; col++) {
        for (var row = desk.r0.toInt(); row < desk.r1; row++) {
          expect(map.isWalkable(Tile(col, row)), isFalse);
        }
      }
      expect(map.isWalkable(at(OfficeSpot.rug)), isTrue);
      expect(map.isWalkable(const Tile(-1, 0)), isFalse);
      expect(map.isWalkable(const Tile(0, 8)), isFalse);
    });

    test('every named spot is a free tile in the map', () {
      for (final spot in OfficeSpot.values) {
        expect(map.spots, contains(spot.name));
        expect(map.isWalkable(at(spot)), isTrue, reason: spot.name);
      }
    });

    test('finds a way between every pair of spots in one-tile steps', () {
      for (final from in OfficeSpot.values) {
        for (final to in OfficeSpot.values) {
          if (at(from) == at(to)) continue;
          final path = map.findPath(at(from), at(to));
          final reason = '${from.name} to ${to.name}';
          expect(path, isNotEmpty, reason: reason);
          expect(path.last, at(to), reason: reason);
          var here = at(from);
          for (final tile in path) {
            expect(map.isWalkable(tile), isTrue, reason: reason);
            expect(
              Facing.ofStep(tile.col - here.col, tile.row - here.row),
              isNotNull,
              reason: reason,
            );
            here = tile;
          }
        }
      }
    });

    test('takes the shortest way and keeps going straight when it can', () {
      // Open floor in front of the room: straight along one row.
      final straight = map.findPath(const Tile(3, 6), const Tile(7, 6));
      expect(straight, const [Tile(4, 6), Tile(5, 6), Tile(6, 6), Tile(7, 6)]);

      // A corner: one turn, not a staircase.
      final corner = map.findPath(const Tile(4, 4), const Tile(6, 6));
      expect(corner, hasLength(4));
      var turns = 0;
      var here = const Tile(4, 4);
      Facing? heading;
      for (final tile in corner) {
        final step = Facing.ofStep(tile.col - here.col, tile.row - here.row);
        if (heading != null && step != heading) turns++;
        heading = step;
        here = tile;
      }
      expect(turns, 1);
    });

    test('has no way onto furniture or to the tile it is on', () {
      final desk = piece('desk').box!;
      expect(
        map.findPath(
          at(OfficeSpot.rug),
          Tile(desk.c0.toInt(), desk.r0.toInt()),
        ),
        isEmpty,
      );
      expect(map.findPath(at(OfficeSpot.rug), at(OfficeSpot.rug)), isEmpty);
    });
  });

  group(IsoDepth, () {
    const desk = IsoBox(0, 0, 2, 1);

    test('someone in front of a wide piece is in front along its length', () {
      for (final col in [0.5, 1.5, 2.5]) {
        expect(
          IsoDepth.isInFront(IsoBox.around(col, 1.5), desk),
          isTrue,
          reason: 'col $col',
        );
      }
      // Beside it, further along the wall: also in front.
      expect(IsoDepth.isInFront(const IsoBox.around(2.5, 0.5), desk), isTrue);
      expect(IsoDepth.isInFront(desk, const IsoBox.around(2.5, 0.5)), isFalse);
    });

    test('a piece is in front of someone standing behind it', () {
      const cabinet = IsoBox(0, 3, 1, 4);
      const behind = IsoBox.around(0.5, 2.5);
      expect(IsoDepth.isInFront(cabinet, behind), isTrue);
      expect(IsoDepth.isInFront(behind, cabinet), isFalse);
    });

    test('the order never flips while someone walks past furniture', () {
      // Along row 1, in front of the desk, in small steps.
      for (var col = 0.5; col <= 4.5; col += 0.05) {
        expect(
          IsoDepth.isInFront(IsoBox.around(col, 1.5), desk),
          isTrue,
          reason: 'col $col',
        );
      }
    });

    test('sorts the whole room back to front', () {
      final standing = [
        for (final piece in map.pieces)
          if (piece.kind == PieceKind.standing) piece,
      ];
      final order = IsoDepth.backToFront([for (final p in standing) p.box!]);
      expect(order.toSet(), hasLength(standing.length));
      // Nothing is drawn before a piece it is in front of.
      for (var early = 0; early < order.length; early++) {
        for (var late = early + 1; late < order.length; late++) {
          final a = standing[order[early]];
          final b = standing[order[late]];
          final aFront = a.box!.c0 >= b.box!.c1 || a.box!.r0 >= b.box!.r1;
          final bFront = b.box!.c0 >= a.box!.c1 || b.box!.r0 >= a.box!.r1;
          expect(aFront && !bFront, isFalse, reason: '${a.name} ${b.name}');
        }
      }
    });
  });

  group('office scripts', () {
    test('there are eleven opening scenes, each with a banner', () {
      expect(IntroScenario.values, hasLength(11));
      for (final scenario in IntroScenario.values) {
        expect(scenario.time, isNotEmpty);
        expect(scenario.title, isNotEmpty);
        expect(scenario.caption, isNotEmpty);
        expect(scenario.script.first, isA<Enter>());
      }
    });

    test('the day picks the scene and the scenes take turns', () {
      final seen = {
        for (var day = 1; day <= IntroScenario.values.length; day++)
          IntroScenario.forDay(DateTime(2026, 12, day)),
      };
      expect(seen, IntroScenario.values.toSet());
      expect(
        IntroScenario.forDay(DateTime(2026, 12, 2, 23, 59)),
        IntroScenario.forDay(DateTime(2026, 12, 2)),
      );
      expect(IntroScenario.values.last.next, IntroScenario.values.first);
    });

    test('signs point at pieces the room has', () {
      final names = {for (final piece in map.pieces) piece.name};
      for (final MapEntry(key: name, value: steps) in scripts.entries) {
        for (final step in steps.whereType<Sign>()) {
          expect(names, contains(step.piece), reason: name);
        }
      }
    });

    test('an emote is never wiped out by the same actor speaking', () {
      for (final MapEntry(key: name, value: steps) in scripts.entries) {
        for (var i = 0; i + 1 < steps.length; i++) {
          final emote = steps[i];
          final next = steps[i + 1];
          if (emote is Emote && next is Say) {
            expect(next.actor, isNot(emote.actor), reason: '$name step $i');
          }
        }
      }
    });

    test('visitors come in by the door and go home', () {
      for (final scenario in IntroScenario.values) {
        final visiting = <Actor>{};
        for (final step in scenario.script) {
          if (step is Enter && step.actor != Actor.intern) {
            expect(step.spot, OfficeSpot.door, reason: scenario.name);
            visiting.add(step.actor);
          }
          if (step is Leave) visiting.remove(step.actor);
        }
        expect(visiting, isEmpty, reason: scenario.name);
      }
    });

    test('every bubble icon is one the scene loads', () {
      for (final MapEntry(key: name, value: steps) in scripts.entries) {
        for (final step in steps) {
          final icon = switch (step) {
            Emote(:final icon) => icon,
            Sign(:final icon) => icon,
            _ => null,
          };
          if (icon == null) continue;
          expect(OfficeGame.iconNames, contains(icon), reason: name);
        }
      }
    });

    test('speech is short enough for a bubble', () {
      for (final MapEntry(key: name, value: steps) in scripts.entries) {
        for (final step in steps) {
          final text = switch (step) {
            Say(:final text) || Sign(:final text) => text,
            _ => null,
          };
          if (text == null) continue;
          expect(text.length, lessThanOrEqualTo(48), reason: '$name: $text');
        }
      }
    });

    test('nobody acts before they are on stage', () {
      for (final scenario in IntroScenario.values) {
        final onStage = <Actor>{};
        for (final step in scenario.script) {
          final actor = switch (step) {
            Enter(:final actor) => null.also(() => onStage.add(actor)),
            WalkTo(:final actor) ||
            Face(:final actor) ||
            Say(:final actor) ||
            Emote(:final actor) ||
            Act(:final actor) ||
            Leave(:final actor) => actor,
            Sign() || Pause() => null,
          };
          if (actor == null) continue;
          expect(onStage, contains(actor), reason: scenario.name);
        }
      }
    });
  });

  group(CharacterSheet, () {
    // Every doctor a player can pick stands in for the intern.
    final sheetNames = {
      for (final actor in Actor.values) actor.name: actor.sheet,
      for (final doctor in Doctor.values) doctor.id: doctor.id,
    };
    for (final MapEntry(key: who, value: file) in sheetNames.entries) {
      test('$who can walk and stand facing every way', () async {
        final sheet = CharacterSheet.fromJson(
          await loadJsonAsset('assets/images/office/characters/$file.json'),
        );
        expect(sheet.cell.width, greaterThan(0));
        expect(sheet.feet.dx, sheet.cell.width / 2);
        expect(sheet.headTop, lessThan(sheet.feet.dy));
        for (final pose in [Pose.idle, Pose.walk]) {
          final animation = sheet.animations[pose];
          expect(animation, isNotNull, reason: pose);
          expect(animation!.frames, greaterThan(1), reason: pose);
          expect(
            animation.rows.keys,
            containsAll(Facing.values.map((f) => f.sheetName)),
            reason: pose,
          );
        }
      });
    }

    for (final doctor in Doctor.values) {
      test('every pose a script asks for is drawn, facing that way, '
          'with ${doctor.id} as the intern', () async {
        final sheets = {
          for (final actor in Actor.values)
            actor: CharacterSheet.fromJson(
              await loadJsonAsset(
                'assets/images/office/characters/'
                '${actor == Actor.intern ? doctor.id : actor.sheet}.json',
              ),
            ),
        };
        for (final MapEntry(key: name, value: steps) in scripts.entries) {
          // Follow where everyone faces through the script.
          final facing = <Actor, Facing>{Actor.intern: Facing.southWest};
          for (final step in steps) {
            switch (step) {
              case Enter(:final actor, :final spot) ||
                  WalkTo(:final actor, :final spot):
                facing[actor] = map.spot(spot).facing;
              case Face(:final actor, facing: final turned):
                facing[actor] = turned;
              case Act(:final actor, :final pose):
                final animation = sheets[actor]!.animations[pose];
                expect(animation, isNotNull, reason: '$name $pose');
                expect(
                  animation!.rows,
                  contains(facing[actor]!.sheetName),
                  reason: '$name: ${actor.name} $pose',
                );
              case Say() || Sign() || Emote() || Pause() || Leave():
                break;
            }
          }
        }
      });
    }
  });
}

extension<T> on T {
  /// Runs [action] for its effect and passes the value on.
  T also(void Function() action) {
    action();
    return this;
  }
}
