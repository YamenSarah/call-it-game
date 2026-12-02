import 'package:app/office/models/character_sheet.dart';
import 'package:app/office/models/facing.dart';
import 'package:app/office/models/idle_activity.dart';
import 'package:app/office/models/intro_scenario.dart';
import 'package:app/office/models/office_layout.dart';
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

  group(OfficeMap, () {
    test('furniture blocks its tiles and rugs do not', () {
      final desk = OfficeLayout.pieces.firstWhere((p) => p.name == 'desk');
      expect(desk.footprint, isNotEmpty);
      for (final tile in desk.footprint) {
        expect(OfficeMap.isWalkable(tile), isFalse, reason: '$tile');
      }
      expect(OfficeMap.isWalkable(OfficeSpot.rug.tile), isTrue);
      expect(OfficeMap.isWalkable(const Tile(-1, 0)), isFalse);
      expect(OfficeMap.isWalkable(const Tile(0, 8)), isFalse);
    });

    test('every named spot is a free tile', () {
      for (final spot in OfficeSpot.values) {
        expect(OfficeMap.isWalkable(spot.tile), isTrue, reason: spot.name);
      }
    });

    test('finds a way between every pair of spots in one-tile steps', () {
      for (final from in OfficeSpot.values) {
        for (final to in OfficeSpot.values) {
          if (from == to) continue;
          final path = OfficeMap.findPath(from.tile, to.tile);
          final reason = '${from.name} to ${to.name}';
          expect(path, isNotEmpty, reason: reason);
          expect(path.last, to.tile, reason: reason);
          var at = from.tile;
          for (final tile in path) {
            expect(OfficeMap.isWalkable(tile), isTrue, reason: reason);
            expect(
              Facing.ofStep(tile.col - at.col, tile.row - at.row),
              isNotNull,
              reason: reason,
            );
            at = tile;
          }
        }
      }
    });

    test('takes the shortest way and keeps going straight when it can', () {
      // Open floor in front of the room: straight along one row.
      final straight = OfficeMap.findPath(const Tile(3, 6), const Tile(7, 6));
      expect(straight, const [Tile(4, 6), Tile(5, 6), Tile(6, 6), Tile(7, 6)]);

      // A corner: one turn, not a staircase.
      final corner = OfficeMap.findPath(const Tile(4, 4), const Tile(6, 6));
      expect(corner, hasLength(4));
      var turns = 0;
      var at = const Tile(4, 4);
      Facing? heading;
      for (final tile in corner) {
        final step = Facing.ofStep(tile.col - at.col, tile.row - at.row);
        if (heading != null && step != heading) turns++;
        heading = step;
        at = tile;
      }
      expect(turns, 1);
    });

    test('has no way onto furniture or to the tile it is on', () {
      final desk = OfficeLayout.pieces.firstWhere((p) => p.name == 'desk');
      expect(
        OfficeMap.findPath(OfficeSpot.rug.tile, desk.footprint.first),
        isEmpty,
      );
      expect(
        OfficeMap.findPath(OfficeSpot.rug.tile, OfficeSpot.rug.tile),
        isEmpty,
      );
    });
  });

  group('office scripts', () {
    test('there are four opening scenes, each with a banner', () {
      expect(IntroScenario.values, hasLength(4));
      for (final scenario in IntroScenario.values) {
        expect(scenario.time, isNotEmpty);
        expect(scenario.title, isNotEmpty);
        expect(scenario.caption, isNotEmpty);
        expect(scenario.script.first, isA<Enter>());
      }
    });

    test('the day picks the scene and the scenes take turns', () {
      final seen = {
        for (var day = 1; day <= 4; day++)
          IntroScenario.forDay(DateTime(2026, 12, day)),
      };
      expect(seen, IntroScenario.values.toSet());
      expect(
        IntroScenario.forDay(DateTime(2026, 12, 2, 23, 59)),
        IntroScenario.forDay(DateTime(2026, 12, 2)),
      );
      expect(IntroScenario.password.next, IntroScenario.pager);
    });

    test('characters only stand on and walk to free tiles', () {
      for (final MapEntry(key: name, value: steps) in scripts.entries) {
        for (final step in steps) {
          final tile = switch (step) {
            Enter(:final tile) || WalkTo(:final tile) => tile,
            _ => null,
          };
          if (tile == null) continue;
          expect(OfficeMap.isWalkable(tile), isTrue, reason: '$name $tile');
        }
      }
    });

    test('signs point at furniture the room has', () {
      final names = {for (final piece in OfficeLayout.pieces) piece.name};
      for (final MapEntry(key: name, value: steps) in scripts.entries) {
        for (final step in steps.whereType<Sign>()) {
          expect(names, contains(step.piece), reason: name);
        }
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
    for (final actor in Actor.values) {
      test('${actor.name} can walk and stand facing every way', () async {
        final sheet = CharacterSheet.fromJson(
          await loadJsonAsset(
            'assets/images/office/characters/${actor.sheet}.json',
          ),
        );
        expect(sheet.cell.width, greaterThan(0));
        expect(sheet.feet.dx, sheet.cell.width / 2);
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

    test('the intern has every pose the scripts ask for', () async {
      final sheet = CharacterSheet.fromJson(
        await loadJsonAsset('assets/images/office/characters/intern.json'),
      );
      for (final MapEntry(key: name, value: steps) in scripts.entries) {
        for (final step in steps.whereType<Act>()) {
          if (step.actor != Actor.intern) continue;
          expect(sheet.animations, contains(step.pose), reason: name);
        }
      }
    });
  });
}

extension<T> on T {
  /// Runs [action] for its effect and passes the value on.
  T also(void Function() action) {
    action();
    return this;
  }
}
