import 'package:app/office/models/facing.dart';
import 'package:app/office/models/office_spot.dart';
import 'package:app/office/models/scene_script.dart';

/// What the intern gets up to between scenes. After the intro the office
/// director plays these at random, one after another, for as long as the
/// office is open. They are only there to make the room feel lived in:
/// the player plays through the UI, not by tapping the room.
enum IdleActivity {
  charting,
  coffee,
  caseFiles,
  leagueBoard,
  window,
  plant,
  locker,
  stretch,
  pagerCheck,
  pace;

  List<SceneStep> get steps => switch (this) {
    IdleActivity.charting => [
      WalkTo.spot(_you, OfficeSpot.desk),
      const Emote(_you, 'monitor', seconds: 1.6),
      const Act(_you, Pose.type, seconds: 5),
      const Pause(0.6),
    ],
    IdleActivity.coffee => [
      WalkTo.spot(_you, OfficeSpot.coffee),
      const Pause(0.5),
      const Face(_you, Facing.southWest),
      const Emote(_you, 'coffee', seconds: 2.4),
      const Act(_you, Pose.drink, seconds: 3),
      const Pause(0.8),
    ],
    IdleActivity.caseFiles => [
      WalkTo.spot(_you, OfficeSpot.cabinet),
      const Pause(0.6),
      const Face(_you, Facing.southWest),
      const Emote(_you, 'chart', seconds: 2),
      const Act(_you, Pose.read, seconds: 4),
    ],
    IdleActivity.leagueBoard => [
      WalkTo.spot(_you, OfficeSpot.board),
      const Emote(_you, 'trophy', seconds: 2),
      const Pause(3),
    ],
    IdleActivity.window => [
      WalkTo.spot(_you, OfficeSpot.window),
      const Emote(_you, 'moon', seconds: 2),
      const Pause(3.5),
    ],
    IdleActivity.plant => [
      WalkTo.spot(_you, OfficeSpot.plant),
      const Emote(_you, 'watering_can', seconds: 2.4),
      const Pause(3),
    ],
    IdleActivity.locker => [
      WalkTo.spot(_you, OfficeSpot.locker),
      const Pause(1.2),
      const Face(_you, Facing.southWest),
      const Emote(_you, 'sandwich', seconds: 2),
      const Pause(2.5),
    ],
    IdleActivity.stretch => [
      WalkTo.spot(_you, OfficeSpot.rug),
      const Emote(_you, 'zzz', seconds: 2.2),
      const Act(_you, Pose.yawn, seconds: 2.4),
      const Pause(1),
    ],
    IdleActivity.pagerCheck => [
      const Face(_you, Facing.southEast),
      const Emote(_you, 'pager', seconds: 2),
      const Act(_you, Pose.pager, seconds: 2.6),
      const Emote(_you, 'sweat', seconds: 1.2),
      const Pause(1.2),
    ],
    IdleActivity.pace => [
      WalkTo.spot(_you, OfficeSpot.front),
      const Pause(1),
      WalkTo.spot(_you, OfficeSpot.rug),
      const Emote(_you, 'dots', seconds: 1.6),
      const Pause(1.6),
    ],
  };
}

const Actor _you = Actor.intern;
