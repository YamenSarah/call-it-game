import 'package:app/daily_case/models/case_models.dart';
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
}
