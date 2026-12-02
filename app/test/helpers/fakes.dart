import 'package:app/daily_case/data/case_repository.dart';
import 'package:app/daily_case/models/case_models.dart';
import 'package:app/diagnosis/data/diagnosis_repository.dart';
import 'package:app/diagnosis/models/diagnosis.dart';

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

const Debrief kTestDebrief = Debrief(
  diagnosis: 'Inferior STEMI',
  pearl: 'Inferior ST elevation with reciprocal changes is a STEMI.',
  author: 'Dr. Test',
  score: 85,
  label: 'Sharp call',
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
  new({this.caseView = kTestCase});

  final CaseView caseView;
  final List<String> calls = [];
  int _wrong = 0;

  @override
  Future<CaseView> fetchToday() async => caseView;

  @override
  Future<CallResult> call({
    required String playId,
    required String answer,
    required List<CardType> flipped,
  }) async {
    calls.add(answer);
    return switch (answer.toLowerCase()) {
      'inferior stemi' => const CallResult(
        verdict: CallVerdict.correct,
        debrief: kTestDebrief,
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
