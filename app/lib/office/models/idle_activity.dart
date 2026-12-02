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
    IdleActivity.charting => const [
      WalkTo.spot(_you, OfficeSpot.desk),
      Emote(_you, 'monitor', seconds: 1.6),
      Act(_you, Pose.type, seconds: 5),
      Pause(0.6),
    ],
    IdleActivity.coffee => const [
      WalkTo.spot(_you, OfficeSpot.coffee),
      Pause(0.5),
      Face(_you, Facing.southWest),
      Emote(_you, 'coffee', seconds: 2.4),
      Act(_you, Pose.drink, seconds: 3),
      Pause(0.8),
    ],
    IdleActivity.caseFiles => const [
      WalkTo.spot(_you, OfficeSpot.cabinet),
      Pause(0.6),
      Face(_you, Facing.southWest),
      Emote(_you, 'chart', seconds: 2),
      Act(_you, Pose.read, seconds: 4),
    ],
    IdleActivity.leagueBoard => const [
      WalkTo.spot(_you, OfficeSpot.board),
      Emote(_you, 'trophy', seconds: 2),
      Pause(3),
    ],
    IdleActivity.window => const [
      WalkTo.spot(_you, OfficeSpot.window),
      Emote(_you, 'moon', seconds: 2),
      Pause(3.5),
    ],
    IdleActivity.plant => const [
      WalkTo.spot(_you, OfficeSpot.plant),
      Emote(_you, 'watering_can', seconds: 2.4),
      Pause(3),
    ],
    IdleActivity.locker => const [
      WalkTo.spot(_you, OfficeSpot.locker),
      Pause(1.2),
      Face(_you, Facing.southWest),
      Emote(_you, 'sandwich', seconds: 2),
      Pause(2.5),
    ],
    IdleActivity.stretch => const [
      WalkTo.spot(_you, OfficeSpot.rug),
      Emote(_you, 'zzz', seconds: 2.2),
      Act(_you, Pose.yawn, seconds: 2.4),
      Pause(1),
    ],
    IdleActivity.pagerCheck => const [
      Face(_you, Facing.southEast),
      Emote(_you, 'pager', seconds: 2),
      Act(_you, Pose.pager, seconds: 2.6),
      Emote(_you, 'sweat', seconds: 1.2),
      Pause(1.2),
    ],
    IdleActivity.pace => const [
      WalkTo.spot(_you, OfficeSpot.front),
      Pause(1),
      WalkTo.spot(_you, OfficeSpot.rug),
      Emote(_you, 'dots', seconds: 1.6),
      Pause(1.6),
    ],
  };
}

const Actor _you = Actor.intern;
