import 'dart:math' as math;

import 'package:app/avatar/models/doctor.dart';
import 'package:app/office/bloc/office_cubit.dart';
import 'package:app/office/components/bubble.dart';
import 'package:app/office/components/office_character.dart';
import 'package:app/office/components/office_floor.dart';
import 'package:app/office/components/office_piece_sprite.dart';
import 'package:app/office/models/character_sheet.dart';
import 'package:app/office/models/facing.dart';
import 'package:app/office/models/intro_scenario.dart';
import 'package:app/office/models/office_grid.dart';
import 'package:app/office/models/office_spot.dart';
import 'package:app/office/models/scene_script.dart';
import 'package:app/office/models/tile.dart';
import 'package:app/office/office_game.dart';
import 'package:flame/components.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group(OfficeGame, () {
    late OfficeCubit office;

    /// A game on a fresh cubit. `testWithGame` builds the game before the
    /// test body runs, so the cubit is made here.
    OfficeGame create({IntroScenario scenario = IntroScenario.pager}) {
      office = OfficeCubit(scenario: scenario);
      addTearDown(office.close);
      return OfficeGame(officeCubit: office, random: math.Random(7));
    }

    /// Runs the game for [seconds] in small steps, as frames would. Like
    /// real frames it lets async work (a bubble loading) finish in between.
    Future<void> run(OfficeGame game, double seconds) async {
      final frames = (seconds / 0.05).round();
      for (var i = 0; i < frames; i++) {
        game.update(0.05);
        if (i % 4 == 0) await Future<void>.delayed(Duration.zero);
      }
    }

    /// Lets the scene hear the cubit's new state (bloc streams are async).
    Future<void> heard(OfficeGame game) async {
      await Future<void>.delayed(Duration.zero);
      game.update(0);
      await game.ready();
    }

    /// Opens the office with no scene to play: the intern on the rug.
    Future<void> openIdle(OfficeGame game) async {
      office.entered(reducedMotion: true);
      await game.ready();
      game.update(0);
      await game.ready();
    }

    testWithGame<OfficeGame>(
      'builds the room from a tile floor and separate pieces',
      create,
      (game) async {
        await game.ready();
        final floor = game.world.children.whereType<OfficeFloor>().single;
        final pieces = game.world.children.whereType<OfficePieceSprite>();

        expect(floor.tileCount, OfficeGrid.cols * OfficeGrid.rows);
        expect(pieces, hasLength(game.map.pieces.length));
        // Nobody is in until the player walks in.
        expect(game.cast, isEmpty);
      },
    );

    testWithGame<OfficeGame>(
      'walks one tile at a time along the grid, never across it',
      create,
      (game) async {
        await openIdle(game);
        final intern = game.intern!;
        expect(intern.tile, game.map.spot(OfficeSpot.rug).tile);

        var arrived = false;
        intern.walkTo(
          game.map.spot(OfficeSpot.desk).tile,
          facing: game.map.spot(OfficeSpot.desk).facing,
          onArrive: () => arrived = true,
        );
        final visited = <Tile>[intern.tile];
        for (var i = 0; i < 200 && !arrived; i++) {
          game.update(0.05);
          if (intern.tile != visited.last) visited.add(intern.tile);
          if (intern.isWalking) expect(intern.pose, Pose.walk);
        }

        expect(arrived, isTrue);
        expect(visited.last, game.map.spot(OfficeSpot.desk).tile);
        for (var i = 1; i < visited.length; i++) {
          final dCol = visited[i].col - visited[i - 1].col;
          final dRow = visited[i].row - visited[i - 1].row;
          expect(
            Facing.ofStep(dCol, dRow),
            isNotNull,
            reason: '${visited[i - 1]} to ${visited[i]}',
          );
        }
        final center = OfficeGrid.tileCenter(
          game.map.spot(OfficeSpot.desk).tile.col,
          game.map.spot(OfficeSpot.desk).tile.row,
        );
        expect(intern.position.x, center.dx);
        expect(intern.position.y, center.dy);
        expect(intern.facing, game.map.spot(OfficeSpot.desk).facing);
        expect(intern.pose, Pose.idle);
      },
    );

    testWithGame<OfficeGame>(
      'swaps the intern for the picked doctor where they stand',
      create,
      (game) async {
        await openIdle(game);
        final intern = game.intern!;
        final tile = intern.tile;
        final facing = intern.facing;
        final before = intern.animation;
        expect(game.imageFor(Actor.intern), Doctor.fallback.sheetImage);

        await game.setDoctor(Doctor.doctor4);
        expect(game.doctor, Doctor.doctor4);
        expect(game.imageFor(Actor.intern), Doctor.doctor4.sheetImage);
        expect(identical(game.intern, intern), isTrue);
        expect(intern.animation, isNot(same(before)));
        expect(intern.tile, tile);
        expect(intern.facing, facing);
        // Visitors keep their own sheets.
        expect(game.imageFor(Actor.nurse), 'office/characters/nurse.png');

        // Quick picks one after another: the last one wins, and the
        // image and layout stay the same doctor's.
        final slow = game.setDoctor(Doctor.doctor2);
        await game.setDoctor(Doctor.doctor4);
        await slow;
        expect(game.doctor, Doctor.doctor4);
        expect(game.imageFor(Actor.intern), Doctor.doctor4.sheetImage);
        final doctor4 = CharacterSheet.fromJson(
          await loadJsonAsset('assets/${Doctor.doctor4.sheetLayout}'),
        );
        expect(game.sheets[Actor.intern]!.cell, doctor4.cell);
      },
    );

    testWithGame<OfficeGame>('faces the way each step goes', create, (
      game,
    ) async {
      await openIdle(game);
      final intern = game.intern!..walkTo(const Tile(6, 4));
      game.update(0.05);
      expect(intern.facing, Facing.southEast);

      await run(game, 3);
      intern.walkTo(const Tile(6, 2));
      game.update(0.05);
      expect(intern.facing, Facing.northEast);
    });

    testWithGame<OfficeGame>(
      'a sign shows its whole line at once; speech types it out',
      create,
      (game) async {
        await openIdle(game);
        const text = 'Alert: Complete med rec.';
        final sign = Bubble(
          kind: BubbleKind.sign,
          anchorAt: () => Vector2(200, 200),
          text: text,
          seconds: 2,
        );
        final speech = Bubble(
          kind: BubbleKind.speech,
          anchorAt: () => Vector2(300, 200),
          text: text,
          seconds: 2,
        );
        game
          ..addBubble(sign)
          ..addBubble(speech);
        await game.ready();
        game.update(0.05);
        expect(sign.shownLength, text.length);
        expect(speech.shownLength, lessThan(text.length));
      },
    );

    testWithGame<OfficeGame>(
      'a walk to a blocked tile ends at once instead of hanging',
      create,
      (game) async {
        await openIdle(game);
        var arrived = false;
        game.intern!.walkTo(
          game.map.blocked.first,
          onArrive: () => arrived = true,
        );

        expect(arrived, isTrue);
        expect(game.intern!.tile, game.map.spot(OfficeSpot.rug).tile);
      },
    );

    testWithGame<OfficeGame>(
      'sorts the intern by the floor they stand on, like a tile RPG',
      create,
      (game) async {
        await openIdle(game);
        final intern = game.intern!;
        OfficePieceSprite sprite(String name) => game.world.children
            .whereType<OfficePieceSprite>()
            .singleWhere((p) => p.piece.name == name);
        final desk = sprite('desk');
        final counter = sprite('coffee_counter');

        // On the rug, just behind the team table in the middle of the room:
        // behind the table, still in front of the counter along the wall.
        expect(intern.tile, game.map.spot(OfficeSpot.rug).tile);
        expect(intern.priority, lessThan(desk.priority));
        expect(intern.priority, greaterThan(counter.priority));

        // Round the table to stand at its front: now in front of it.
        var arrived = false;
        intern.walkTo(
          game.map.spot(OfficeSpot.desk).tile,
          onArrive: () => arrived = true,
        );
        for (var i = 0; i < 200 && !arrived; i++) {
          game.update(0.05);
        }
        expect(arrived, isTrue);
        expect(intern.priority, greaterThan(desk.priority));

        // Straight behind the table again: back behind it.
        final box = desk.piece.box!;
        final behind = Tile(box.c0.toInt(), box.r0.toInt() - 1);
        intern.walkTo(behind);
        await run(game, 6);
        expect(intern.tile, behind);
        expect(intern.priority, lessThan(desk.priority));
        expect(intern.priority, greaterThan(counter.priority));
      },
    );

    testWithGame<OfficeGame>(
      'plays the opening scene, tells the cubit, then idles at random',
      create,
      (game) async {
        await game.ready();
        office.entered(reducedMotion: false);
        await heard(game);

        expect(game.director.isIntroPlaying, isTrue);
        expect(game.intern!.tile, game.map.spot(OfficeSpot.door).tile);
        expect(game.intern!.isWalking, isTrue);

        // The pager scene: walk to the desk, pages pile up.
        await run(game, 6);
        await game.ready();
        expect(game.intern!.tile, game.map.spot(OfficeSpot.desk).tile);
        expect(game.world.children.whereType<Bubble>(), isNotEmpty);
        expect(office.state.phase, OfficePhase.intro);

        await run(game, 30);
        expect(game.director.isIntroPlaying, isFalse);
        expect(office.state.phase, OfficePhase.idle);

        // Then one activity after another, never the same twice running.
        final seen = [game.director.currentActivity];
        for (var i = 0; i < 240; i++) {
          await run(game, 0.5);
          final now = game.director.currentActivity;
          if (now != seen.last) seen.add(now);
        }
        expect(seen.whereType<Object>().length, greaterThan(4));
        expect(seen.toSet().length, greaterThan(3));
        expect(game.cast.keys, [Actor.intern]);
      },
    );

    for (final scenario in IntroScenario.values) {
      testWithGame<OfficeGame>(
        'the ${scenario.name} scene plays to its end',
        () => create(scenario: scenario),
        (game) async {
          await game.ready();
          office.entered(reducedMotion: false);
          await heard(game);
          for (var i = 0; i < 60; i++) {
            await run(game, 1);
            if (office.state.phase == OfficePhase.idle) break;
          }
          await game.ready();

          expect(office.state.phase, OfficePhase.idle);
          expect(game.intern, isNotNull);
        },
      );
    }

    testWithGame<OfficeGame>(
      'a visitor comes in by the door and leaves by it',
      () => create(scenario: IntroScenario.signOut),
      (game) async {
        await game.ready();
        office.entered(reducedMotion: false);
        await heard(game);
        await run(game, 3);
        await game.ready();
        expect(game.cast.keys, containsAll([Actor.intern, Actor.resident]));
        final resident = game.cast[Actor.resident]!;

        await run(game, 4);
        expect(resident.tile, game.map.spot(OfficeSpot.visitor).tile);

        await run(game, 30);
        await game.ready();
        expect(game.cast.keys, [Actor.intern]);
        expect(game.world.children.whereType<OfficeCharacter>(), hasLength(1));
      },
    );

    testWithGame<OfficeGame>(
      'skipping a scene clears the stage and settles the intern',
      () => create(scenario: IntroScenario.preRounds),
      (game) async {
        await game.ready();
        office.entered(reducedMotion: false);
        await heard(game);
        await run(game, 6);
        await game.ready();
        expect(game.cast, hasLength(2));

        office.introFinished();
        await heard(game);

        expect(game.cast.keys, [Actor.intern]);
        expect(game.intern!.tile, game.map.spot(OfficeSpot.rug).tile);
        expect(game.world.children.whereType<Bubble>(), isEmpty);
        expect(game.director.isIntroPlaying, isFalse);
      },
    );

    testWithGame<OfficeGame>(
      'reduced motion keeps the intern still on the rug',
      create,
      (game) async {
        await openIdle(game);
        await run(game, 20);

        expect(game.intern!.tile, game.map.spot(OfficeSpot.rug).tile);
        expect(game.intern!.isWalking, isFalse);
        expect(game.director.currentActivity, isNull);
        expect(game.world.children.whereType<Bubble>(), isEmpty);
      },
    );

    testWithGame<OfficeGame>(
      'replaying from settings starts the next scene',
      create,
      (game) async {
        await openIdle(game);
        office
          ..setReducedMotion(reducedMotion: false)
          ..playNextScene();
        await heard(game);

        expect(office.state.scenario, IntroScenario.pager.next);
        expect(game.director.isIntroPlaying, isTrue);
      },
    );
  });
}
