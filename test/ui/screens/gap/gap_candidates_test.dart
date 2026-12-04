import 'package:budget/application/gap_review.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/l10n/app_localizations_fr.dart';
import 'package:budget/ui/screens/gap/gap_logic.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/gap_review_setup.dart';

Future<GapReviewState> _open(GapHarness h) {
  h.container.listen(gapReviewProvider(gapAccount), (_, _) {});
  return h.container.read(gapReviewProvider(gapAccount).future);
}

GapLine _missing(String ref) => GapLine(
  kind: GapLineKind.missing,
  key: ref,
  day: mockupBankTx(ref).bookingDate,
  bank: mockupBankTx(ref),
);

GapLine _absent(String id) => GapLine(
  kind: GapLineKind.absent,
  key: id,
  day: mockupEntry(id).date,
  entry: mockupEntry(id),
);

List<String> _keys(List<GapLine> lines) => [for (final l in lines) l.key];

void main() {
  final fr = AppLocalizationsFr();

  group('pickCandidates', () {
    test('a bank transaction is offered every entry of the account, closest '
        'amount first', () async {
      final h = await gapHarness();
      final state = await _open(h);

      final keys = _keys(pickCandidates(state, _missing('b8')));

      // b8 is 6,80: 9,50, 12,00, 14,50, 18,90, 27,30, 34,99, 62,15, 86,40...
      expect(keys.take(8), ['a5', 'a10', 'a8', 'a6', 'a9', 'a4', 'a7', 'a3']);
      expect(keys, hasLength(13));
      expect(keys, containsAll(['a1', 'a2', 'a11', 'a12', 'e-before']));
    });

    test('an entry is offered every known bank transaction of the account, '
        'matched, paired and before the period', () async {
      final h = await gapHarness();
      await h.container.read(bankSyncRepositoryProvider).importNew([
        mockupBankTx('b11'),
      ]);
      final state = await _open(h);

      final keys = _keys(pickCandidates(state, _absent('a5')));

      // a5 is 9,50: b8 6,80 (missing), b4 34,99 (pointed), b10 23,20...
      expect(keys.first, 'b8');
      expect(keys, containsAll(['b1', 'b4', 'b7', 'b11', 'b12']));
    });

    test('at the same amount gap, a free line comes before a linked one even '
        'when the linked one is closer in date', () async {
      final h = await gapHarness(
        extraEntries: [
          gapEntry('t-free', DateTime(2026, 11, 10), -6215, 'Libre'),
        ],
      );
      final state = await _open(h);

      // 62,15 on 19/11: a7 (62,15, 17/11) is pointed, t-free (10/11) is free.
      final picked = GapLine(
        kind: GapLineKind.missing,
        key: 'b-x',
        day: DateTime(2026, 11, 19),
        bank: gapBank('b-x', DateTime(2026, 11, 19), -6215, 'CB TEST'),
      );
      final keys = _keys(pickCandidates(state, picked));

      expect(keys.take(2), ['t-free', 'a7']);
    });
  });

  group('badges and notes', () {
    test('a free line has no badge, a paired one is already linked', () async {
      final h = await gapHarness();
      final state = await _open(h);
      final candidates = pickCandidates(state, _missing('b8'));
      GapLine line(String key) => candidates.firstWhere((l) => l.key == key);

      expect(pickBadge(state, line('a5')), GapPickBadge.none);
      expect(pickBadge(state, line('a4')), GapPickBadge.linked);
      expect(pickBadge(state, line('a8')), GapPickBadge.linked);
      expect(pickBadge(state, line('a1')), GapPickBadge.linked);
    });

    test('a free entry before the period is out of the period', () async {
      final h = await gapHarness();
      final state = await _open(h);
      final candidates = pickCandidates(state, _missing('b8'));

      final old = candidates.firstWhere((l) => l.key == 'e-before');

      expect(pickBadge(state, old), GapPickBadge.outOfPeriod);
    });

    test('the note of a linked bank transaction names its entry', () async {
      final h = await gapHarness();
      final state = await _open(h);
      final candidates = pickCandidates(state, _absent('a5'));

      final note = pickLinkedNote(
        fr,
        'fr',
        candidates.firstWhere((l) => l.key == 'b4'),
      );

      expect(note, contains('Amazon'));
      expect(note, contains('du 11 nov.'));
      expect(note, contains('la saisie redeviendra absente ou en attente'));
    });

    test('the note of a linked entry names its bank transaction', () async {
      final h = await gapHarness();
      final state = await _open(h);
      final candidates = pickCandidates(state, _missing('b8'));

      final note = pickLinkedNote(
        fr,
        'fr',
        candidates.firstWhere((l) => l.key == 'a4'),
      );

      expect(note, contains('Liée à CB AMAZON PAYMENTS du 15 nov.'));
      expect(note, contains('la transaction redeviendra manquante'));
    });

    test('a free candidate has no note', () async {
      final h = await gapHarness();
      final state = await _open(h);
      final candidates = pickCandidates(state, _missing('b8'));

      expect(
        pickLinkedNote(fr, 'fr', candidates.firstWhere((l) => l.key == 'a5')),
        isNull,
      );
    });
  });
}
