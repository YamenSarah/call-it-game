import 'package:app/office/models/facing.dart';
import 'package:app/office/models/office_spot.dart';
import 'package:app/office/models/scene_script.dart';
import 'package:app/office/models/tile.dart';

/// The short scenes that open the Intern office (GDD "The office"): a few
/// seconds poking fun at intern year. They joke about the job, never about
/// patients. One plays on the first visit of the day; a tap skips it.
enum IntroScenario {
  pager(
    time: '3:02 a.m.',
    title: 'Dinner',
    caption: 'Your pager has never once been quiet.',
  ),
  preRounds(
    time: '6:40 a.m.',
    title: 'Pre-rounds',
    caption: 'Rounds wait for no one.',
  ),
  coffee(
    time: '2:15 p.m.',
    title: 'Coffee',
    caption: 'Be nice to the nurses. Always.',
  ),
  password(
    time: '11:48 p.m.',
    title: 'One last note',
    caption: 'The computer always wins.',
  );

  new({required this.time, required this.title, required this.caption});

  /// The clock on the scene's banner.
  final String time;
  final String title;

  /// The line that stays on the banner after the scene.
  final String caption;

  /// The scene for a calendar day, so each day opens differently and
  /// everyone sees the same one.
  static IntroScenario forDay(DateTime day) {
    final dayNumber = DateTime.utc(
      day.year,
      day.month,
      day.day,
    ).difference(DateTime.utc(2026)).inDays;
    return values[dayNumber % values.length];
  }

  IntroScenario get next => values[(index + 1) % values.length];

  List<SceneStep> get script => switch (this) {
    IntroScenario.pager => _pager,
    IntroScenario.preRounds => _preRounds,
    IntroScenario.coffee => _coffee,
    IntroScenario.password => _password,
  };
}

const Actor _you = Actor.intern;

final List<SceneStep> _pager = [
  Enter.at(_you, OfficeSpot.door),
  const Emote(_you, 'sandwich', seconds: 2.4),
  WalkTo.spot(_you, OfficeSpot.desk),
  const Face(_you, Facing.southWest),
  const Say(_you, 'Dinner. At 3 a.m.', seconds: 1.8),
  const Sign('desk', 'Bed 12: Tylenol?', icon: 'pager'),
  const Sign('desk', 'Bed 14: also Tylenol', icon: 'pager'),
  const Emote(_you, 'sweat'),
  const Sign('desk', "Bed 9: just checking you're up", icon: 'pager'),
  const Act(_you, Pose.facepalm, seconds: 1),
  const Say(_you, 'Love that for me.', seconds: 1.8),
];

final List<SceneStep> _preRounds = [
  Enter.at(_you, OfficeSpot.rug),
  const Act(_you, Pose.yawn, seconds: 1.6),
  Enter.at(Actor.resident, OfficeSpot.door),
  WalkTo.spot(Actor.resident, OfficeSpot.visitor),
  const Face(_you, Facing.northEast),
  const Say(Actor.resident, 'Morning! Ready to present all 14 patients?'),
  const Say(_you, 'Of course!', seconds: 1.4),
  const Say(Actor.resident, 'Great. Rounds are in five minutes.'),
  const Emote(_you, 'exclaim', seconds: 1.6),
  const Leave(Actor.resident),
  const Pause(0.8),
  const Say(_you, '...five?', seconds: 1.6),
];

final List<SceneStep> _coffee = [
  Enter.at(_you, OfficeSpot.rug),
  const Emote(_you, 'tired', seconds: 1.6),
  WalkTo.spot(_you, OfficeSpot.coffee),
  const Say(_you, 'Coffee. Finally.', seconds: 1.6),
  const Sign('coffee_table', 'Empty.', icon: 'coffee', seconds: 1.6),
  const Act(_you, Pose.facepalm, seconds: 1.2),
  Enter.at(Actor.nurse, OfficeSpot.door),
  const WalkTo(Actor.nurse, Tile(5, 1), facing: Facing.northWest),
  const Face(_you, Facing.southEast),
  const Say(Actor.nurse, 'Fresh pot at the nurses’ station, doc.'),
  const Emote(_you, 'star', seconds: 1.8),
  const Say(_you, 'You are my hero.', seconds: 1.6),
  const Leave(Actor.nurse),
];

final List<SceneStep> _password = [
  Enter.at(_you, OfficeSpot.desk),
  const Act(_you, Pose.type, seconds: 1.6),
  const Sign('desk', 'Password expired.', icon: 'monitor'),
  const Emote(_you, 'dots', seconds: 1.4),
  const Act(_you, Pose.type, seconds: 1.4),
  const Sign(
    'desk',
    'It can’t match your last 24 passwords.',
    icon: 'monitor',
    seconds: 2.2,
  ),
  const Face(_you, Facing.southWest),
  const Emote(_you, 'angry', seconds: 1.8),
  const Say(_you, 'It was only Password25.', seconds: 2),
];
