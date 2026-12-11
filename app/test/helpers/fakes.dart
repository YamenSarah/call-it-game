import 'package:app/audio/sound_player.dart';
import 'package:app/avatar/data/avatar_repository.dart';
import 'package:app/avatar/models/doctor.dart';
import 'package:app/career/models/career.dart';
import 'package:app/career/models/locker.dart';
import 'package:app/daily_case/data/case_repository.dart';
import 'package:app/daily_case/models/case_models.dart';
import 'package:app/diagnosis/data/diagnosis_repository.dart';
import 'package:app/diagnosis/models/diagnosis.dart';
import 'package:app/league/data/league_repository.dart';
import 'package:app/league/models/league.dart';
import 'package:app/stats/data/stats_repository.dart';
import 'package:app/stats/models/player_stats.dart';

/// A small case that never changes, for widget and golden tests.
const CaseView kTestCase = CaseView(
  id: 'test-case',
  playId: 'test-play',
  chiefComplaint: '62-year-old man with crushing chest pain',
  vitals: {'HR': '104', 'BP': '152/94', 'SpO2': '95%'},
  cards: [
    WorkupCard(
      type: CardType.history,
      label: 'History',
      finding: 'Pain radiates to the left arm and jaw.',
    ),
    WorkupCard(
      type: CardType.exam,
      label: 'Exam',
      finding: 'Diaphoretic and anxious.',
    ),
    WorkupCard(
      type: CardType.labs,
      label: 'Labs',
      finding: 'Troponin 1,240 ng/L.',
    ),
    WorkupCard(
      type: CardType.imaging,
      label: 'Chest X-ray',
      finding: 'No widened mediastinum.',
    ),
    WorkupCard(
      type: CardType.test,
      label: 'ECG',
      finding: 'ST elevation in II, III and aVF.',
    ),
  ],
);

/// A slice of the server's workup menu, a few items per card.
const List<MenuItem> kTestMenu = [
  MenuItem(
    id: 'history.onset',
    card: CardType.history,
    label: 'How it started',
    minutes: 2,
  ),
  MenuItem(
    id: 'history.past',
    card: CardType.history,
    label: 'Past illnesses',
    minutes: 2,
  ),
  MenuItem(
    id: 'history.meds',
    card: CardType.history,
    label: 'Medicines, allergies',
    minutes: 2,
  ),
  MenuItem(
    id: 'exam.general',
    card: CardType.exam,
    label: 'General look',
    minutes: 2,
  ),
  MenuItem(
    id: 'exam.head',
    card: CardType.exam,
    label: 'Head, eyes, ears, throat',
    minutes: 2,
  ),
  MenuItem(id: 'exam.neck', card: CardType.exam, label: 'Neck', minutes: 2),
  MenuItem(id: 'exam.heart', card: CardType.exam, label: 'Heart', minutes: 2),
  MenuItem(id: 'exam.lungs', card: CardType.exam, label: 'Lungs', minutes: 2),
  MenuItem(
    id: 'exam.abdomen',
    card: CardType.exam,
    label: 'Abdomen',
    minutes: 2,
  ),
  MenuItem(
    id: 'exam.limbs',
    card: CardType.exam,
    label: 'Limbs, pulses',
    minutes: 2,
  ),
  MenuItem(id: 'exam.neuro', card: CardType.exam, label: 'Neuro', minutes: 2),
  MenuItem(
    id: 'labs.cbc',
    card: CardType.labs,
    label: 'Blood count',
    minutes: 3,
  ),
  MenuItem(
    id: 'labs.bmp',
    card: CardType.labs,
    label: 'Electrolytes, kidney',
    minutes: 3,
  ),
  MenuItem(
    id: 'labs.troponin',
    card: CardType.labs,
    label: 'Troponin',
    minutes: 3,
  ),
  MenuItem(
    id: 'labs.ddimer',
    card: CardType.labs,
    label: 'D-dimer',
    minutes: 3,
  ),
  MenuItem(
    id: 'imaging.cxr',
    card: CardType.imaging,
    label: 'Chest X-ray',
    minutes: 6,
  ),
  MenuItem(
    id: 'imaging.echo',
    card: CardType.imaging,
    label: 'Echo',
    minutes: 12,
  ),
  MenuItem(
    id: 'imaging.ct_chest',
    card: CardType.imaging,
    label: 'CT chest (PE study)',
    minutes: 12,
  ),
  MenuItem(id: 'test.ecg', card: CardType.test, label: 'ECG', minutes: 4),
  MenuItem(
    id: 'test.glucose',
    card: CardType.test,
    label: 'Fingerstick glucose',
    minutes: 4,
  ),
  MenuItem(
    id: 'test.urine_dip',
    card: CardType.test,
    label: 'Urine dipstick',
    minutes: 4,
  ),
];

/// [kTestCase] played by ordering from [kTestMenu] with 30 minutes.
const CaseView kTestPickCase = CaseView(
  id: 'test-pick-case',
  playId: 'test-play',
  chiefComplaint: '62-year-old man with crushing chest pain',
  vitals: {'HR': '104', 'BP': '152/94', 'SpO2': '95%'},
  mode: CaseMode.pick,
  budget: 30,
  menu: kTestMenu,
  cards: [
    WorkupCard(type: CardType.history, label: 'History'),
    WorkupCard(type: CardType.exam, label: 'Exam'),
    WorkupCard(type: CardType.labs, label: 'Labs'),
    WorkupCard(type: CardType.imaging, label: 'Imaging'),
    WorkupCard(type: CardType.test, label: 'Tests'),
  ],
);

/// Results [FakeCaseRepository] gives for [kTestPickCase].
const Map<String, String> kTestResults = {
  'history.onset': 'Crushing pain came on an hour ago while shovelling snow.',
  'exam.general': 'Sweaty and anxious.',
  'labs.troponin': 'High-sensitivity troponin 1,240 ng/L (normal under 20).',
  'test.ecg': 'ST elevation in II, III and aVF.',
};

extension CaseViewProgress on CaseView {
  /// This case as a reload sees it, with saved [progress].
  CaseView copyWithProgress(
    CaseProgress progress, {
    CaseVariant variant = CaseVariant.daily,
  }) => CaseView(
    id: id,
    playId: playId,
    chiefComplaint: chiefComplaint,
    vitals: vitals,
    cards: cards,
    tokens: tokens,
    patient: patient,
    symptoms: symptoms,
    progress: progress,
    variant: variant,
    mode: mode,
    budget: budget,
    menu: menu,
  );
}

const Debrief kTestDebrief = Debrief(
  diagnosis: 'Inferior STEMI',
  pearl: 'Inferior ST elevation with reciprocal changes is a STEMI.',
  author: 'Dr. Test',
  score: 85,
  label: 'Sharp call',
  decidingChecks: ['ECG'],
  xpGained: 85,
  career: kTestCareer,
  locker: LockerGain(
    stamp: Stamp(id: 'cardiology', name: 'Cardiology'),
    newStamp: true,
    unlocked: ['Clean call'],
  ),
);

/// An MS3 most of the way to Intern.
const Career kTestCareer = Career(
  xp: 640,
  next: Rank(id: 'intern', name: 'Intern', xp: 1000, office: 'Intern workroom'),
);

/// The case that tipped the player over 1,000 XP.
const Career kPromotedCareer = Career(
  xp: 1045,
  rank: Rank(id: 'intern', name: 'Intern', xp: 1000, office: 'Intern workroom'),
  next: Rank(id: 'resident', name: 'Resident', xp: 3000, office: 'Call room'),
);

/// What the server sends after the third wrong call.
const Debrief kTransferredDebrief = Debrief(
  diagnosis: 'Inferior STEMI',
  pearl: 'Inferior ST elevation with reciprocal changes is a STEMI.',
  author: 'Dr. Test',
  score: 0,
  label: 'Transferred',
);

/// Answers "inferior stemi" as correct and "acs" as a near miss. Like the
/// server, the third wrong call ends the case with a transferred debrief.
class FakeCaseRepository implements CaseRepository {
  new({
    this.caseView = kTestCase,
    this.results = kTestResults,
    this.correctDebrief = kTestDebrief,
  });

  /// What a correct call returns.
  final Debrief correctDebrief;

  final CaseView caseView;
  final List<String> calls = [];
  final List<CardType> flips = [];

  /// How many flips to fail before taking one, like a flaky network.
  int failFlips = 0;

  @override
  Future<void> flip({required String playId, required CardType card}) async {
    if (failFlips > 0) {
      failFlips -= 1;
      throw Exception('offline');
    }
    flips.add(card);
  }

  int _wrong = 0;

  int fetches = 0;

  /// Items ordered, in order; results come from [results] or read normal.
  final List<String> ordered = [];
  final Map<String, String> results;
  final List<List<String>> callOrders = [];

  /// Fails the next order, like a dropped connection.
  bool failOrders = false;

  @override
  Future<OrderUpdate> order({
    required String playId,
    required List<String> items,
  }) async {
    if (failOrders) throw Exception('offline');
    ordered.addAll(items.where((id) => !ordered.contains(id)));
    final orders = [
      for (final id in ordered)
        if (caseView.menu.where((item) => item.id == id).firstOrNull
            case final item?)
          OrderResult(
            item: id,
            card: item.card,
            label: item.label,
            minutes: item.minutes,
            result: results[id] ?? 'Normal.',
          ),
    ];
    return OrderUpdate(
      orders: orders,
      minutes: orders.fold(0, (sum, order) => sum + order.minutes),
    );
  }

  @override
  Future<CaseView> fetchToday() async {
    fetches += 1;
    return caseView;
  }

  @override
  Future<CallResult> call({
    required String playId,
    required String answer,
    required List<CardType> flipped,
    List<String> orders = const [],
  }) async {
    calls.add(answer);
    callOrders.add(orders);
    return switch (answer.toLowerCase()) {
      'inferior stemi' => CallResult(
        verdict: CallVerdict.correct,
        debrief: correctDebrief,
      ),
      'acs' => const CallResult(verdict: CallVerdict.nearMiss),
      _ => CallResult(
        verdict: CallVerdict.wrong,
        debrief: ++_wrong >= 3 ? kTransferredDebrief : null,
      ),
    };
  }
}

/// A few vocabulary entries, enough to show suggestions in tests.
const List<Diagnosis> kTestDiagnoses = [
  Diagnosis(name: 'Acute coronary syndrome', aliases: ['ACS']),
  Diagnosis(name: 'Aortic dissection'),
  Diagnosis(
    name: 'Inferior STEMI',
    aliases: ['inferior MI', 'inferior myocardial infarction'],
  ),
  Diagnosis(name: 'Myocardial infarction', aliases: ['MI', 'heart attack']),
  Diagnosis(name: 'Pericarditis'),
  Diagnosis(name: 'Pneumonia'),
  Diagnosis(name: 'Pulmonary embolism', aliases: ['PE']),
  Diagnosis(name: 'STEMI', aliases: ['ST elevation myocardial infarction']),
];

/// Serves [kTestDiagnoses], or fails when [fails] is set.
class FakeDiagnosisRepository implements DiagnosisRepository {
  new({this.diagnoses = kTestDiagnoses, this.fails = false});

  final List<Diagnosis> diagnoses;
  final bool fails;

  @override
  Future<List<Diagnosis>> fetchAll() async {
    if (fails) throw DiagnosisRepositoryException(503);
    return diagnoses;
  }
}

/// Stats for a player a few cases in.
const PlayerStats kTestStats = PlayerStats(
  played: 12,
  solved: 10,
  solveRate: 83,
  averageScore: 71,
  labels: {
    'Sharp call': 4,
    'Solid workup': 4,
    'Got there': 2,
    'Transferred': 2,
  },
  currentStreak: 5,
  bestStreak: 9,
  callOutAvailable: true,
  career: kTestCareer,
  locker: kTestLocker,
);

/// A few stamps and achievements in, one on the way.
const Locker kTestLocker = Locker(
  stamps: [
    Stamp(id: 'emergency', name: 'Emergency', earned: true),
    Stamp(id: 'internal', name: 'Internal'),
    Stamp(id: 'cardiology', name: 'Cardiology', earned: true),
    Stamp(id: 'pulmonology', name: 'Pulmonary'),
    Stamp(id: 'gastro', name: 'GI', earned: true),
    Stamp(id: 'endocrine', name: 'Endocrine'),
    Stamp(id: 'neurology', name: 'Neurology'),
    Stamp(id: 'infectious', name: 'Infectious', earned: true),
    Stamp(id: 'surgery', name: 'Surgery'),
    Stamp(id: 'obgyn', name: 'OB/GYN'),
    Stamp(id: 'pediatrics', name: 'Pediatrics'),
    Stamp(id: 'psychiatry', name: 'Psychiatry'),
  ],
  achievements: [
    Achievement(
      id: 'first_shift',
      name: 'First shift',
      goal: 'Finish your first case',
      target: 1,
      progress: 1,
      earned: true,
    ),
    Achievement(
      id: 'clean_call',
      name: 'Clean call',
      goal: 'Call it right after ordering only the check that settles it',
      target: 1,
    ),
    Achievement(
      id: 'full_week',
      name: 'Full week',
      goal: 'Reach a 7-shift streak',
      target: 7,
      progress: 5,
    ),
  ],
);

class FakeStatsRepository implements StatsRepository {
  new({this.stats = kTestStats, this.fail = false});

  PlayerStats stats;
  bool fail;
  int fetches = 0;

  @override
  Future<PlayerStats> fetch(DateTime today) async {
    fetches += 1;
    if (fail) throw StatsRepositoryException(503);
    return stats;
  }
}

/// Remembers what was asked of it instead of making noise.
class RecordingSoundPlayer implements SoundPlayer {
  final List<Sfx> played = [];
  bool sound = true;
  bool music = true;
  bool musicStarted = false;
  bool paused = false;

  @override
  void configure({required bool sound, required bool music}) {
    this.sound = sound;
    this.music = music;
  }

  @override
  void play(Sfx sound) => played.add(sound);

  @override
  void startMusic() => musicStarted = true;

  @override
  void setPaused({required bool paused}) => this.paused = paused;

  @override
  Future<void> dispose() async {}
}

/// Two leagues, the first with a board of four.
const List<League> kTestLeagues = [
  League(code: 'K7QM2X', name: 'Night float', members: 4, you: 'Sam'),
  League(code: 'P3RT9Z', name: '4 West', members: 2, you: 'Sam'),
];

const List<BoardRow> kTestBoardRows = [
  BoardRow(rank: 1, name: 'Dr. Lee', score: 92, played: 1, solved: 1),
  BoardRow(rank: 2, name: 'Sam', score: 85, played: 1, solved: 1, you: true),
  BoardRow(rank: 3, name: 'Priya', score: 0, played: 1, solved: 0),
  BoardRow(rank: 4, name: 'Night owl', score: 0, played: 0, solved: 0),
];

/// Leagues kept in memory, like the server would for one player.
class FakeLeagueRepository implements LeagueRepository {
  new({
    List<League> leagues = const [],
    this.fail = false,
    this.failList = false,
  }) : leagues = [...leagues];

  final List<League> leagues;
  bool fail;

  /// Fails only the list of the player's leagues.
  bool failList;
  final List<String> requests = [];

  /// Invites the fake knows about, by code.
  final Map<String, LeagueInvite> invites = {
    'H8VW4N': const LeagueInvite(code: 'H8VW4N', name: 'MS3s', members: 7),
  };

  void _check() {
    if (fail) throw LeagueRepositoryException(503);
  }

  @override
  Future<List<League>> mine() async {
    requests.add('mine');
    _check();
    if (failList) throw LeagueRepositoryException(500);
    return [...leagues];
  }

  @override
  Future<League> create({required String name, required String you}) async {
    requests.add('create $name as $you');
    _check();
    final league = League(code: 'N3WL3G', name: name, members: 1, you: you);
    leagues.insert(0, league);
    return league;
  }

  @override
  Future<LeagueInvite> preview(String code) async {
    requests.add('preview $code');
    _check();
    final invite = invites[code.toUpperCase()];
    if (invite == null) {
      throw LeagueRepositoryException(404, 'No league with that invite code');
    }
    return invite;
  }

  @override
  Future<League> join({required String code, required String you}) async {
    requests.add('join $code as $you');
    final invite = await preview(code);
    final league = League(
      code: invite.code,
      name: invite.name,
      members: invite.members + 1,
      you: you,
    );
    leagues.insert(0, league);
    return league;
  }

  @override
  Future<void> leave(String code) async {
    requests.add('leave $code');
    _check();
    leagues.removeWhere((league) => league.code == code);
  }

  @override
  Future<LeagueBoard> board(
    String code,
    LeaguePeriod period,
    DateTime today,
  ) async {
    requests.add('board $code ${period.name}');
    _check();
    return LeagueBoard(code: code, period: period, rows: kTestBoardRows);
  }

  @override
  Uri inviteLink(String code) =>
      Uri.parse('https://call-it.test/')
          .replace(queryParameters: {'league': code});
}

/// Keeps the pick in memory. [server] is what the server says; [device] the
/// copy on this device. [failFetch] makes the server unreachable.
class FakeAvatarRepository implements AvatarRepository {
  new({this.server, this.device, this.failFetch = false});

  Doctor? server;
  Doctor? device;
  bool failFetch;
  final List<Doctor> saved = [];

  @override
  Future<Doctor?> cached() async => device;

  @override
  Future<Doctor?> fetch() async {
    if (failFetch) throw AvatarRepositoryException(503);
    return server;
  }

  @override
  Future<void> save(Doctor doctor) async {
    saved.add(doctor);
    device = doctor;
    server = doctor;
  }
}
