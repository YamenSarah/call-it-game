import 'package:app/office/models/facing.dart';
import 'package:app/office/models/office_spot.dart';
import 'package:app/office/models/scene_script.dart';

/// The short scenes that open the Intern office (GDD "The office"): a few
/// seconds poking fun at intern year. Each retells a situation residents
/// report again and again (sources: the project's office/scenarios-real.md).
/// They joke about the job, never about patients, and nurses only ever help.
/// One plays on the first visit of the day; Skip ends it. The order mixes
/// solo scenes with visits, so two days in a row never feel alike.
enum IntroScenario {
  pager(
    time: '3:02 a.m.',
    title: 'Dinner',
    caption: 'The pager knows when you sit down.',
  ),
  preRounds(
    time: '6:55 a.m.',
    title: 'Pre-rounds',
    caption: 'Labs result the minute rounds end.',
  ),
  discharge(
    time: '11:58 a.m.',
    title: 'Discharge by noon',
    caption: 'Noon is a state of mind.',
  ),
  firstWeek(
    time: '9:10 p.m.',
    title: 'First week',
    caption: 'The nurses have seen many Julys.',
  ),
  fax(
    time: '10:20 a.m.',
    title: 'Outside records',
    caption: 'Medicine still runs on fax.',
  ),
  signOut(
    time: '6:58 p.m.',
    title: 'Sign-out',
    caption: 'There is no quick sign-out.',
  ),
  consult(
    time: '1:40 p.m.',
    title: 'The consult',
    caption: 'Always have a question.',
  ),
  notes(time: '4:45 p.m.', title: 'Notes', caption: 'Copy-forward is forever.'),
  medRec(
    time: '11:48 p.m.',
    title: 'One last order',
    caption: 'The alert always wins.',
  ),
  noonConference(
    time: '12:05 p.m.',
    title: 'Noon conference',
    caption: 'Protected time, in theory.',
  ),
  postCall(
    time: '7:05 a.m.',
    title: 'Post-call',
    caption: 'Post-call ends when the notes do.',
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
    IntroScenario.discharge => _discharge,
    IntroScenario.firstWeek => _firstWeek,
    IntroScenario.fax => _fax,
    IntroScenario.signOut => _signOut,
    IntroScenario.consult => _consult,
    IntroScenario.notes => _notes,
    IntroScenario.medRec => _medRec,
    IntroScenario.noonConference => _noonConference,
    IntroScenario.postCall => _postCall,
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
const Actor _nurse = Actor.nurse;

// Night float: the pager goes the moment the intern sits down to eat.
const List<SceneStep> _pager = [
  Enter.at(_you, OfficeSpot.door),
  Emote(_you, 'sandwich', seconds: 2.4),
  WalkTo.spot(_you, OfficeSpot.desk),
  Face(_you, Facing.southWest),
  Say(_you, 'First bite since noon.', seconds: 1.6),
  Sign('desk', 'Bed 12: K 3.2. Replace?', icon: 'pager'),
  Say(_you, 'Yes. Ordering.', seconds: 1.4),
  Sign('desk', 'Pharmacy: K order needs a route.', icon: 'pager'),
  Sign('desk', 'Bed 4: new temp 101.8.', icon: 'pager'),
  Emote(_you, 'exclaim', seconds: 1.2),
  Pause(1),
  Say(_you, 'Back soon, sandwich.', seconds: 1.6),
  WalkTo.spot(_you, OfficeSpot.door),
  Pause(1),
  Sign('clock', '6:10 a.m.'),
  WalkTo.spot(_you, OfficeSpot.desk),
  Face(_you, Facing.southWest),
  Say(_you, 'Breakfast, then.', seconds: 2),
];

// Morning labs are drawn at six and land after rounds.
const List<SceneStep> _preRounds = [
  Enter.at(_you, OfficeSpot.desk),
  Act(_you, Pose.type, seconds: 1.4),
  Sign('desk', 'Morning labs: pending.', icon: 'monitor'),
  Enter.at(_resident, OfficeSpot.door),
  WalkTo.spot(_resident, OfficeSpot.visitor),
  Face(_resident, Facing.northWest),
  Face(_you, Facing.southEast),
  Say(_resident, "Rounds! What's the potassium?"),
  Say(_you, 'Pending.', seconds: 1.4),
  Say(_resident, 'Hemoglobin?', seconds: 1.4),
  Emote(_you, 'sweat', seconds: 1.2),
  Pause(1),
  Say(_you, '...Also pending.', seconds: 1.6),
  Leave(_resident, wait: true),
  Sign('clock', '9:31 a.m.'),
  Sign('desk', 'All morning labs resulted.', icon: 'monitor', seconds: 2),
  Face(_you, Facing.southWest),
  Say(_you, "K 3.9. Hgb stable. Everyone's fine.", seconds: 2),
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
  Sign(
    'desk',
    'Transport: next wheelchair 5 p.m.',
    icon: 'pager',
    seconds: 2.2,
  ),
  Act(_you, Pose.facepalm, seconds: 1.2),
  Say(_you, 'Technically, it was by noon.', seconds: 2),
];

// July: an experienced nurse offers the order set the new intern was
// staring at.
const List<SceneStep> _firstWeek = [
  Enter.at(_you, OfficeSpot.desk),
  Sign('desk', 'New admission: orders needed.', icon: 'monitor'),
  Act(_you, Pose.type, seconds: 1),
  Face(_you, Facing.southWest),
  Emote(_you, 'dots', seconds: 1.6),
  Enter.at(_nurse, OfficeSpot.door),
  WalkTo.spot(_nurse, OfficeSpot.visitor),
  Face(_nurse, Facing.northWest),
  Face(_you, Facing.southEast),
  Say(_nurse, 'New admit in 6. Want the usual?'),
  Say(_you, 'The... usual?', seconds: 1.4),
  Say(_nurse, 'Diet, VTE ppx, bowel regimen, PRN Tylenol?'),
  Emote(_you, 'star', seconds: 1.4),
  Pause(1),
  Say(_you, 'Yes. That. Thank you.', seconds: 1.8),
  Leave(_nurse, wait: true),
];

const List<SceneStep> _fax = [
  Enter.at(_you, OfficeSpot.desk),
  Sign('desk', 'Outside records: sent by fax.', icon: 'monitor'),
  Face(_you, Facing.southWest),
  Say(_you, "Of course it's a fax.", seconds: 1.6),
  WalkTo.spot(_you, OfficeSpot.papers),
  Pause(0.4),
  Face(_you, Facing.southWest),
  Act(_you, Pose.read, seconds: 1.2),
  Sign('printer', 'Page 1 of 212'),
  Act(_you, Pose.read, seconds: 1.2),
  Sign('printer', 'Page 212: fax cover sheet.'),
  Act(_you, Pose.facepalm, seconds: 1.2),
  Say(_you, 'For the discharge summary.', seconds: 2),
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
  Say(_resident, 'Oh, and bed 7 might crash.'),
  Emote(_you, 'exclaim', seconds: 1.4),
  Leave(_resident, wait: true),
  Say(_you, '...Which one is bed 7?', seconds: 2),
];

// A consult call with no question in it.
const List<SceneStep> _consult = [
  Enter.at(_you, OfficeSpot.desk),
  Sign('wall_phone', 'Calling GI...', icon: 'phone'),
  Face(_you, Facing.southWest),
  Say(_you, 'Hi! Calling about bed 14.', seconds: 1.6),
  Sign('wall_phone', "GI: Sure. What's the question?", icon: 'phone'),
  Emote(_you, 'sweat', seconds: 1.2),
  Pause(1),
  Say(_you, 'Um... what would you do?', seconds: 1.8),
  Sign('wall_phone', 'GI: Call me back with a question.', icon: 'phone'),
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
  Act(_you, Pose.type, seconds: 1.2),
  Sign('desk', 'Deleted: 2 lines.', icon: 'monitor'),
  Sign('desk', 'Copied forward: 6 days of vitals.', icon: 'monitor'),
  Say(_resident, "...That's longer.", seconds: 1.6),
  Leave(_resident, wait: true),
  Sign('desk', 'Progress note: 11 pages', icon: 'monitor', seconds: 2),
];

// The admission med rec alert fires every time orders open until it's done.
const List<SceneStep> _medRec = [
  Enter.at(_you, OfficeSpot.desk),
  Act(_you, Pose.type, seconds: 1.2),
  Sign('desk', 'Alert: Complete med rec.', icon: 'monitor'),
  Act(_you, Pose.type, seconds: 1),
  Sign('desk', 'Alert: Complete med rec.', icon: 'monitor'),
  Emote(_you, 'dots', seconds: 1.2),
  Act(_you, Pose.type, seconds: 1),
  Sign('desk', 'Alert: Complete med rec.', icon: 'monitor'),
  Face(_you, Facing.southWest),
  Emote(_you, 'angry', seconds: 1.4),
  Pause(1),
  Say(_you, 'I am DOING the med rec.', seconds: 2),
  Sign('desk', 'Alert: Complete med rec.', icon: 'monitor', seconds: 2),
];

// Free lunch at protected teaching time, and a page.
const List<SceneStep> _noonConference = [
  Enter.at(_you, OfficeSpot.rug),
  Sign('coffee_counter', 'Noon conference: free pizza!', icon: 'pizza'),
  Emote(_you, 'star', seconds: 1.2),
  WalkTo.spot(_you, OfficeSpot.coffee),
  Sign('coffee_counter', 'Page: bed 6, new chest pain.', icon: 'pager'),
  Emote(_you, 'exclaim', seconds: 1.2),
  WalkTo.spot(_you, OfficeSpot.door),
  Pause(1),
  Sign('clock', '12:55 p.m.'),
  WalkTo.spot(_you, OfficeSpot.coffee),
  Sign('coffee_counter', 'Pizza: gone.', icon: 'pizza'),
  Face(_you, Facing.southWest),
  Act(_you, Pose.facepalm, seconds: 1.2),
  Say(_you, '...Protected time.', seconds: 1.8),
];

const List<SceneStep> _postCall = [
  Enter.at(_you, OfficeSpot.desk),
  Face(_you, Facing.southWest),
  Act(_you, Pose.yawn, seconds: 1.4),
  Say(_you, '24 hours done. Going home.', seconds: 1.8),
  Sign('desk', 'Notes unsigned: 6', icon: 'monitor'),
  Emote(_you, 'tired', seconds: 1.4),
  Face(_you, Facing.northEast),
  Act(_you, Pose.type, seconds: 2),
  Sign('clock', '10:58 a.m.'),
  Sign('desk', 'Notes unsigned: 0', icon: 'monitor'),
  Face(_you, Facing.southWest),
  Say(_you, 'Two minutes to spare. Again.', seconds: 2),
];
