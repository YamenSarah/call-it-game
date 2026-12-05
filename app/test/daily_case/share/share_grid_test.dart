import 'package:app/daily_case/bloc/case_bloc.dart';
import 'package:app/daily_case/models/case_models.dart';
import 'package:app/daily_case/share/share_grid.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  group(ShareGrid, () {
    test('marks flipped cards orange in the fixed card order', () {
      expect(ShareGrid.cards([CardType.test, CardType.history]), '🟧⬛⬛⬛🟧');
      expect(ShareGrid.cards([]), '⬛⬛⬛⬛⬛');
    });

    test('shows hearts left, then hearts lost', () {
      expect(ShareGrid.hearts(3), '❤️❤️❤️');
      expect(ShareGrid.hearts(1), '❤️🤍🤍');
      expect(ShareGrid.hearts(0), '🤍🤍🤍');
    });

    test('builds the text with header, cards, hearts, score and label', () {
      const state = CaseState(
        status: CaseStatus.debrief,
        caseView: kTestCase,
        hearts: 2,
        flipped: [CardType.labs, CardType.test],
        debrief: kTestDebrief,
      );
      expect(
        ShareGrid.text(state, kTestDebrief, DateTime(2026, 12, 2)),
        'Call It · Dec 2, 2026\n'
        '⬛⬛🟧⬛🟧\n'
        '❤️❤️🤍 85 · Sharp call',
      );
    });

    test('says Zebra Friday in the header', () {
      final state = CaseState(
        status: CaseStatus.debrief,
        caseView: kTestCase.copyWithProgress(
          const CaseProgress(),
          variant: CaseVariant.zebraFriday,
        ),
        debrief: kTestDebrief,
      );
      expect(
        ShareGrid.text(state, kTestDebrief, DateTime(2026, 12, 4)),
        startsWith('Call It · Dec 4, 2026 · 🦓 Zebra Friday\n'),
      );
    });

    test('never names the diagnosis', () {
      const state = CaseState(
        status: CaseStatus.debrief,
        caseView: kTestCase,
        hearts: 0,
        debrief: kTransferredDebrief,
      );
      final text = ShareGrid.text(state, kTransferredDebrief, DateTime(2026));
      expect(text, isNot(contains(kTransferredDebrief.diagnosis)));
      expect(text, endsWith('🤍🤍🤍 0 · Transferred'));
    });
  });
}
