import 'package:app/diagnosis/models/diagnosis.dart';
import 'package:app/diagnosis/search/diagnosis_search.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

void main() {
  group('foldDiagnosis', () {
    test('matches the server: case, accents, punctuation, ae/oe', () {
      expect(
        foldDiagnosis('  Guillain-Barré   syndrome. '),
        'guillain barre syndrome',
      );
      expect(foldDiagnosis('Sjögren'), 'sjogren');
      expect(foldDiagnosis('Sjo\u0308gren'), 'sjogren');
      expect(foldDiagnosis('Haemorrhagic stroke'), 'hemorrhagic stroke');
      expect(foldDiagnosis('Oesophageal varices'), 'esophageal varices');
      expect(foldDiagnosis("Wegener's"), 'wegener s');
    });
  });

  group(DiagnosisSearch, () {
    final search = DiagnosisSearch(kTestDiagnoses);
    List<String> names(String query, {int limit = 6}) => [
      for (final match in search.suggest(query, limit: limit))
        match.diagnosis.name,
    ];

    test('suggests nothing for fewer than two letters', () {
      expect(names(''), isEmpty);
      expect(names('p'), isEmpty);
      expect(DiagnosisSearch.empty.suggest('pneumonia'), isEmpty);
    });

    test('ranks exact, then prefix, then word prefix, then anywhere', () {
      expect(names('inf'), [
        'Inferior STEMI',
        'STEMI',
        'Myocardial infarction',
      ]);
      expect(names('pulmonary embolism'), ['Pulmonary embolism']);
      expect(names('arct'), [
        'STEMI',
        'Inferior STEMI',
        'Myocardial infarction',
      ]);
    });

    test('breaks ties by shorter name, then alphabetically', () {
      expect(names('in'), ['Inferior STEMI', 'STEMI', 'Myocardial infarction']);
      expect(names('pu'), ['Pulmonary embolism']);
      expect(names('ac'), ['Acute coronary syndrome']);
    });

    test('matches an alias and says which one', () {
      final matches = search.suggest('heart att');
      expect(matches, [
        const DiagnosisMatch(
          Diagnosis(
            name: 'Myocardial infarction',
            aliases: ['MI', 'heart attack'],
          ),
          matchedAlias: 'heart attack',
        ),
      ]);
    });

    test('prefers the name to an alias when both match as well', () {
      final match = search.suggest('stemi').first;
      expect(match.diagnosis.name, 'STEMI');
      expect(match.matchedAlias, isNull);
    });

    test('matches every word of a multi-word query in any order', () {
      expect(names('infarction myo'), [
        'STEMI',
        'Inferior STEMI',
        'Myocardial infarction',
      ]);
    });

    test('folds British spelling in the query', () {
      final british = DiagnosisSearch(const [
        Diagnosis(name: 'Subarachnoid hemorrhage', aliases: ['SAH']),
      ]);
      expect(british.suggest('subarachnoid haem'), hasLength(1));
    });

    test('caps the number of suggestions', () {
      expect(names('a', limit: 2), isEmpty);
      expect(names('in', limit: 1), ['Inferior STEMI']);
    });
  });
}
