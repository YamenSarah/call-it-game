import 'package:app/office/models/facing.dart';
import 'package:app/office/models/office_spot.dart';
import 'package:app/office/models/scene_script.dart';

/// The short scenes that open the Intern office (GDD "The office"): a few
/// seconds poking fun at intern year. They joke about the job, never about
/// patients, and nurses only ever help. One plays on the first visit of the
/// day; Skip ends it. The order mixes solo scenes with visits, so two days
/// in a row never feel alike.
enum IntroScenario {
  pager(
    time: '3:02 a.m.',
    title: 'Dinner',
    caption: 'Your pager has never once been quiet.',
  ),
  discharge(
    time: '11:58 a.m.',
    title: 'Discharge by noon',
    caption: 'Noon is a state of mind.',
  ),
  preRounds(
    time: '6:40 a.m.',
    title: 'Pre-rounds',
    caption: 'Rounds wait for no one.',
  ),
  fax(
    time: '10:20 a.m.',
    title: 'Outside records',
    caption: 'Medicine still runs on fax.',
  ),
  coffee(
    time: '2:15 p.m.',
    title: 'Coffee',
    caption: 'Be nice to the nurses. Always.',
  ),
  signOut(
    time: '6:58 p.m.',
    title: 'Sign-out',
    caption: 'There is no quick sign-out.',
  ),
  password(
    time: '11:48 p.m.',
    title: 'One last note',
    caption: 'The computer always wins.',
  ),
  noonConference(
    time: '12:05 p.m.',
    title: 'Noon conference',
    caption: 'Every answer earns homework.',
  ),
  postCall(
    time: '8:30 a.m.',
    title: 'Post-call',
    caption: 'Read receipts are forever.',
  ),
  notes(time: '4:45 p.m.', title: 'Notes', caption: 'Copy-forward is forever.');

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
    IntroScenario.discharge => _discharge,
    IntroScenario.preRounds => _preRounds,
    IntroScenario.fax => _fax,
    IntroScenario.coffee => _coffee,
    IntroScenario.signOut => _signOut,
    IntroScenario.password => _password,
    IntroScenario.noonConference => _noonConference,
    IntroScenario.postCall => _postCall,
    IntroScenario.notes => _notes,
  };
}

// How these are written (the director's rules):
// - An `Emote` does not hold the scene and the same actor's next bubble
//   replaces it, so an emote followed by that actor's `Say` has a `Pause`
//   between them.
// - Visitors `Enter` at the door, `WalkTo` their spot and `Leave` before
//   the end. The intern stays on stage.
// - Poses are drawn for a few directions only (docs/art.md), so the intern
//   turns to the room (`Face` south-west) before a yawn, a facepalm or a
//   read. Typing faces the desk.
// - Spoken lines are at most 48 characters.

const Actor _you = Actor.intern;
const Actor _resident = Actor.resident;

const List<SceneStep> _pager = [
  Enter.at(_you, OfficeSpot.door),
  Emote(_you, 'sandwich', seconds: 2.4),
  WalkTo.spot(_you, OfficeSpot.desk),
  Face(_you, Facing.southWest),
  Say(_you, 'Dinner. At 3 a.m.', seconds: 1.8),
  Sign('desk', 'Bed 12: Tylenol?', icon: 'pager'),
  Sign('desk', 'Bed 14: also Tylenol', icon: 'pager'),
  Emote(_you, 'sweat'),
  Sign('desk', "Bed 9: just checking you're up", icon: 'pager'),
  Act(_you, Pose.facepalm, seconds: 1),
  Say(_you, 'Love that for me.', seconds: 1.8),
];

const List<SceneStep> _discharge = [
  Enter.at(_you, OfficeSpot.desk),
  Act(_you, Pose.type, seconds: 1.4),
  Sign('desk', 'Discharge order signed.', icon: 'monitor'),
  Sign('clock', '11:59 a.m.'),
  Face(_you, Facing.southWest),
  Emote(_you, 'trophy', seconds: 1.4),
  Pause(1),
  Say(_you, 'Discharged before noon. Nailed it.', seconds: 1.8),
  Sign('desk', 'Transport: next available 5 p.m.', icon: 'pager', seconds: 2.2),
  Act(_you, Pose.facepalm, seconds: 1.2),
  Say(_you, 'Technically, it was by noon.', seconds: 2),
];

const List<SceneStep> _preRounds = [
  Enter.at(_you, OfficeSpot.rug),
  Act(_you, Pose.yawn, seconds: 1.6),
  Enter.at(_resident, OfficeSpot.door),
  WalkTo.spot(_resident, OfficeSpot.visitor),
  Face(_you, Facing.northEast),
  Say(_resident, 'Morning! Ready to present all 14 patients?'),
  Say(_you, 'Of course!', seconds: 1.4),
  Say(_resident, 'Great. Rounds are in five minutes.'),
  Emote(_you, 'exclaim', seconds: 1.6),
  Leave(_resident),
  Pause(1.2),
  Say(_you, '...five?', seconds: 1.6),
];

const List<SceneStep> _fax = [
  Enter.at(_you, OfficeSpot.desk),
  Sign('desk', 'Outside records: sent by fax.', icon: 'monitor'),
  Face(_you, Facing.southWest),
  Say(_you, 'Really? A fax?', seconds: 1.6),
  WalkTo.spot(_you, OfficeSpot.papers),
  Pause(0.4),
  Face(_you, Facing.southWest),
  Act(_you, Pose.read, seconds: 1.2),
  Sign('paper_stack', 'Page 1 of 212'),
  Act(_you, Pose.read, seconds: 1.2),
  Sign('paper_stack', 'Page 212 of 212'),
  Say(_you, "Where's the discharge summary?", seconds: 1.8),
  Sign('paper_stack', 'To follow by mail.', seconds: 2),
  Act(_you, Pose.facepalm, seconds: 1.2),
];

const List<SceneStep> _coffee = [
  Enter.at(_you, OfficeSpot.rug),
  Emote(_you, 'tired', seconds: 1.6),
  WalkTo.spot(_you, OfficeSpot.coffee),
  Say(_you, 'Coffee. Finally.', seconds: 1.6),
  Sign('coffee_table', 'Empty.', icon: 'coffee', seconds: 1.6),
  Face(_you, Facing.southWest),
  Act(_you, Pose.facepalm, seconds: 1.2),
  Enter.at(Actor.nurse, OfficeSpot.door),
  WalkTo.spot(Actor.nurse, OfficeSpot.coffeeVisitor),
  Face(_you, Facing.southEast),
  Say(Actor.nurse, 'Fresh pot at the nurses’ station, doc.'),
  Emote(_you, 'star', seconds: 1.4),
  Pause(1),
  Say(_you, 'You are my hero.', seconds: 1.6),
  Leave(Actor.nurse),
];

// The intern is the night intern arriving; the day resident hands over.
const List<SceneStep> _signOut = [
  Enter.at(_you, OfficeSpot.rug),
  Enter.at(_resident, OfficeSpot.door),
  WalkTo.spot(_resident, OfficeSpot.visitor),
  Face(_you, Facing.northEast),
  Say(_resident, 'Got a sec? Quick sign-out.'),
  Act(_resident, Pose.talk, seconds: 2.4),
  Sign('clock', '7:46 p.m.'),
  Say(_resident, "...and that's the short version."),
  Emote(_you, 'tired', seconds: 1.4),
  Pause(1),
  Say(_resident, 'Oh, one more. Quick one.'),
  Emote(_you, 'zzz', seconds: 2),
  Leave(_resident, wait: true),
];

const List<SceneStep> _password = [
  Enter.at(_you, OfficeSpot.desk),
  Act(_you, Pose.type, seconds: 1.6),
  Sign('desk', 'Password expired.', icon: 'monitor'),
  Emote(_you, 'dots', seconds: 1.4),
  Act(_you, Pose.type, seconds: 1.4),
  Sign(
    'desk',
    'It can’t match your last 24 passwords.',
    icon: 'monitor',
    seconds: 2.2,
  ),
  Face(_you, Facing.southWest),
  Emote(_you, 'angry', seconds: 1.4),
  Pause(1),
  Say(_you, 'It was only Password25.', seconds: 2),
];

const List<SceneStep> _noonConference = [
  Enter.at(_you, OfficeSpot.rug),
  Enter.at(_resident, OfficeSpot.door),
  WalkTo.spot(_resident, OfficeSpot.visitor),
  Face(_you, Facing.northEast),
  Say(_resident, 'Pop quiz! Causes of low sodium?'),
  Say(_you, 'Um... SIADH?', seconds: 1.6),
  Say(_resident, 'Good. And?', seconds: 1.4),
  Emote(_you, 'sweat', seconds: 1.2),
  Pause(1),
  Say(_you, '...also SIADH?', seconds: 1.6),
  Say(_resident, '...Honestly, it usually is.', seconds: 2),
  Leave(_resident),
];

const List<SceneStep> _postCall = [
  Enter.at(_you, OfficeSpot.desk),
  Face(_you, Facing.southWest),
  Act(_you, Pose.yawn, seconds: 1.4),
  Say(_you, 'Post-call. Bed. Then more bed.', seconds: 1.8),
  Sign('desk', 'Chat: Can anyone cover today?', icon: 'monitor'),
  Emote(_you, 'exclaim', seconds: 1.2),
  Pause(1),
  WalkTo.spot(_you, OfficeSpot.door),
  Say(_you, "Didn't see it. Already gone.", seconds: 1.6),
  Sign('desk', 'Read 8:31 a.m.', icon: 'monitor', seconds: 2),
  Act(_you, Pose.facepalm, seconds: 1.2),
];

const List<SceneStep> _notes = [
  Enter.at(_you, OfficeSpot.desk),
  Act(_you, Pose.type, seconds: 1.2),
  Enter.at(_resident, OfficeSpot.door),
  WalkTo.spot(_resident, OfficeSpot.visitor),
  Face(_resident, Facing.northWest),
  Face(_you, Facing.southEast),
  Say(_resident, 'Your notes are long. Trim them?'),
  Face(_you, Facing.northEast),
  Act(_you, Pose.type, seconds: 1.4),
  Sign('desk', 'Progress note: 41 pages', icon: 'monitor'),
  Say(_resident, "That's longer.", seconds: 1.6),
  Leave(_resident, wait: true),
  Sign(
    'desk',
    'Autosaved. Progress note: 42 pages',
    icon: 'monitor',
    seconds: 2,
  ),
];
