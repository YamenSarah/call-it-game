import 'package:app/daily_case/models/case_models.dart';
import 'package:app/daily_case/view/widgets/debrief_panel.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group(CaseView, () {
    Map<String, dynamic> json({Object? patient, Object? symptoms}) => {
      'id': 'c1',
      'playId': 'p1',
      'chiefComplaint': 'Cough',
      'vitals': <String, String>{},
      'cards': <Object>[],
      'patient': ?patient,
      'symptoms': ?symptoms,
    };

    test('reads the bedside patient and symptom bubbles', () {
      final view = CaseView.fromJson(
        json(patient: 'older_man', symptoms: ['lungs', 'fever']),
      );

      expect(view.patient, 'older_man');
      expect(view.symptoms, [SymptomIcon.lungs, SymptomIcon.fever]);
    });

    test('reads Zebra Friday, and anything else as a daily case', () {
      expect(
        CaseView.fromJson({...json(), 'variant': 'zebraFriday'}).isZebraFriday,
        isTrue,
      );
      expect(CaseView.fromJson(json()).variant, CaseVariant.daily);
      expect(
        CaseView.fromJson({...json(), 'variant': 'party'}).variant,
        CaseVariant.daily,
      );
    });

    test('works without them and drops unknown symptoms', () {
      expect(CaseView.fromJson(json()).symptoms, isEmpty);
      expect(CaseView.fromJson(json(symptoms: ['heart', 'spleen'])).symptoms, [
        SymptomIcon.heart,
      ]);
    });
  });

  group(Debrief, () {
    Map<String, dynamic> json() => {
      'diagnosis': 'Inferior STEMI',
      'pearl': 'A pearl.',
      'author': 'Dr. Test',
      'score': 35,
      'label': 'Lucky guess',
    };

    test('reads a lucky guess and its deciding checks', () {
      final debrief = Debrief.fromJson({
        ...json(),
        'luckyGuess': true,
        'decidingChecks': const [
          {'type': 'exam', 'label': 'Exam'},
          {'type': 'test', 'label': 'Tonometry'},
        ],
      });

      expect(debrief.luckyGuess, isTrue);
      expect(debrief.decidingChecks, ['Exam', 'Tonometry']);
      expect(
        DebriefPanel.decidingLine(debrief),
        'Called before the deciding check (Exam or Tonometry): a quarter of '
        'the points',
      );
    });

    test('works without them from an older server', () {
      final debrief = Debrief.fromJson(json());

      expect(debrief.luckyGuess, isFalse);
      expect(debrief.decidingChecks, isEmpty);
      expect(DebriefPanel.decidingLine(debrief), isNull);
    });
  });
}
