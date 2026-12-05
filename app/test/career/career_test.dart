import 'package:app/career/models/career.dart';
import 'package:app/career/models/locker.dart';
import 'package:app/career/view/career_panel.dart';
import 'package:app/daily_case/models/case_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

Future<void> pumpPanel(WidgetTester tester, Widget panel) => tester.pumpWidget(
  MaterialApp(
    theme: testTheme(),
    home: Scaffold(body: panel),
  ),
);

void main() {
  group(Career, () {
    test('measures progress through the current rank', () {
      expect(kTestCareer.progress, closeTo(0.64, 0.001));
      expect(kTestCareer.xpToNext, 360);
      expect(kPromotedCareer.progress, closeTo(0.0225, 0.001));
    });

    test('is full at the top of the ladder', () {
      const top = Career(
        xp: 30000,
        rank: Rank(
          id: 'head',
          name: 'Department Head',
          xp: 25000,
          office: 'The corner office',
        ),
      );
      expect(top.progress, 1);
      expect(top.xpToNext, 0);
      expect(CareerPanel.nextLine(top), 'Top of the ladder');
    });

    test('reads the debrief’s XP and promotion', () {
      final debrief = Debrief.fromJson(const {
        'diagnosis': 'Inferior STEMI',
        'pearl': 'p',
        'author': 'a',
        'score': 95,
        'label': 'Sharp call',
        'xpGained': 95,
        'rankUp': true,
        'career': {
          'xp': 1045,
          'rank': {
            'id': 'intern',
            'name': 'Intern',
            'xp': 1000,
            'office': 'Intern workroom',
          },
          'next': {
            'id': 'resident',
            'name': 'Resident',
            'xp': 3000,
            'office': 'Call room',
          },
        },
      });
      expect(debrief.rankUp, isTrue);
      expect(debrief.xpGained, 95);
      expect(debrief.career, kPromotedCareer);
    });

    test('an older server’s debrief has no career', () {
      final debrief = Debrief.fromJson(const {
        'diagnosis': 'd',
        'pearl': 'p',
        'author': 'a',
        'score': 0,
        'label': 'Transferred',
      });
      expect(debrief.career, isNull);
      expect(debrief.rankUp, isFalse);
    });
  });

  group(Locker, () {
    test('reads the stamp card and achievements', () {
      final locker = Locker.fromJson(const {
        'stamps': [
          {'id': 'cardiology', 'name': 'Cardiology', 'earned': true},
          {'id': 'neurology', 'name': 'Neurology', 'earned': false},
        ],
        'achievements': [
          {
            'id': 'full_week',
            'name': 'Full week',
            'goal': 'Reach a 7-shift streak',
            'target': 7,
            'progress': 5,
            'earned': false,
          },
        ],
      });
      expect(locker.stampsEarned, 1);
      expect(locker.achievementsEarned, 0);
      expect(locker.achievements.single.progress, 5);
    });

    test('reads what a case added', () {
      final gain = LockerGain.fromJson(const {
        'stamp': {'id': 'emergency', 'name': 'Emergency', 'isNew': true},
        'unlocked': [
          {'id': 'first_shift', 'name': 'First shift'},
        ],
      });
      expect(gain.newStamp, isTrue);
      expect(gain.unlocked, ['First shift']);
      expect(gain.isEmpty, isFalse);
      expect(
        const LockerGain(
          stamp: Stamp(id: 'x', name: 'X'),
        ).isEmpty,
        isTrue,
      );
    });
  });

  group(CareerPanel, () {
    testWidgets('shows the rank, XP and what is left to the next rank', (
      tester,
    ) async {
      await pumpPanel(tester, const CareerPanel(career: kTestCareer));
      expect(find.text('MS3'), findsOneWidget);
      expect(find.text('640'), findsOneWidget);
      expect(find.text('360 XP to Intern'), findsOneWidget);
    });

    testWidgets('on the debrief, shows XP earned and a promotion', (
      tester,
    ) async {
      await pumpPanel(
        tester,
        const CareerPanel(career: kPromotedCareer, xpGained: 95, rankUp: true),
      );
      expect(find.text('PROMOTED'), findsOneWidget);
      expect(find.text('Intern'), findsOneWidget);
      expect(find.text('+95'), findsOneWidget);
      expect(find.text('1,955 XP to Resident'), findsOneWidget);
    });
  });
}
