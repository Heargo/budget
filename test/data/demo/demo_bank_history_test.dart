import 'package:budget/application/bank_links.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/data/demo/demo_bank_source.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/bank_links_setup.dart';
import '../../helpers/pump_app.dart';

const _cc = DemoData.currentAccountId;
const _joint = DemoData.jointAccountId;

void main() {
  // BANK_HIST of docs/product/maquette/index.html (today is 27 Nov 2026).
  // (label, account, day of Nov 2026, cents, label of the entry carrying it)
  const history = [
    ('CB SNCF CONNECT PARIS', _cc, 27, -6700, null),
    ('PAYPAL *SPOTIFY 35314', _cc, 27, -1099, null),
    ('CB CARREFOUR CITY 25/11', _cc, 26, -2340, 'Carrefour City'),
    ('CB SUMUP *LE PETIT BIS', _cc, 26, -5400, null),
    ('CB PHARMACIE DU MARCHE', _joint, 25, -1280, 'Pharmacie du Marché'),
    ('VIR CPAM PARIS REMB SOINS', _cc, 25, 1850, 'Remboursement santé'),
    ('CB PATHE BEAUGRENELLE', _joint, 24, -2100, 'Cinéma'),
    ('VIR SEPA LIVRET A', _cc, 23, -30000, 'Virement → Livret A'),
    ('CB MONOPRIX 0412', _cc, 23, -3875, null),
    ('CB LECLERC DRIVE', _joint, 22, -6130, null),
    ('PRLV NAVIGO ANNUEL', _cc, 8, -8640, 'Navigo'),
    ('PRLV SEPA LOYER SCI', _cc, 3, -89000, 'Loyer'),
    ('PRLV BASIC FIT FRANCE', _cc, 2, -2990, null),
    ('VIR SEPA SALAIRE ACME', _cc, 1, 265000, 'Salaire'),
    // The older operations of source bank, each carried by its line.
    ('CB AUCHAN', _cc, -1, -24605, 'Auchan'),
    ('CB TOTAL ENERGIES', _cc, 10, -6220, 'Essence'),
    ('CB RESTAURANTS', _cc, 12, -13930, 'Restaurants'),
    ('CB CINEMA CONCERT', _cc, 15, -9600, 'Cinéma et concert'),
    ('PRLV ABONNEMENTS', _cc, 17, -4798, 'Abonnements'),
    ('CB PHARMACIE', _cc, 20, -4200, 'Pharmacie'),
    ('CB COURSES DU MOIS', _joint, 6, -15320, 'Courses du mois'),
    ('CB RESTAURANT', _joint, 14, -6200, 'Restaurant'),
  ];

  test('the demo database holds the 22 bank transactions, each '
      'with the entry carrying it, without calling the bank', () async {
    final db = await demoDatabase();
    final forbidden = ForbiddenBankSource();
    final container = bankLinksContainer(db, forbidden);
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
    container.listen(bankHistoryProvider, (_, _) {});

    final items = await container.read(bankHistoryProvider.future);

    expect(items, hasLength(22));
    for (final (label, account, day, cents, entryLabel) in history) {
      final item = items.singleWhere((i) => i.bank.rawLabel == label);
      expect(item.bank.accountId, account, reason: label);
      expect(item.bank.bookingDate, DateTime(2026, 11, day), reason: label);
      expect(item.bank.amount.cents, cents, reason: label);
      if (entryLabel == null) {
        expect(item.entry, isNull, reason: label);
      } else {
        expect(item.entry?.label, entryLabel, reason: label);
      }
    }
    expect(forbidden.calls, 0);
  });

  test('the demo operations of the mockup are there, among them Salle de '
      'sport on 31 Oct and Courses drive on 17 Nov', () async {
    final db = await demoDatabase();
    final container = bankLinksContainer(db, ForbiddenBankSource());
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
    final all = await container
        .read(transactionRepositoryProvider)
        .watchAll()
        .first;

    // (label, account, date, cents, source)
    final expected = [
      (
        'Boulangerie',
        _cc,
        DateTime(2026, 11, 27),
        -420,
        TransactionSource.manual,
      ),
      (
        'Carrefour City',
        _cc,
        DateTime(2026, 11, 26),
        -2340,
        TransactionSource.matched,
      ),
      (
        'Le Petit Bistrot',
        _cc,
        DateTime(2026, 11, 26),
        -4500,
        TransactionSource.manual,
      ),
      (
        'Pharmacie du Marché',
        _joint,
        DateTime(2026, 11, 25),
        -1280,
        TransactionSource.bank,
      ),
      ('Spotify', _cc, DateTime(2026, 11, 25), -1099, TransactionSource.manual),
      (
        'Remboursement santé',
        _cc,
        DateTime(2026, 11, 25),
        1850,
        TransactionSource.bank,
      ),
      (
        'Cinéma',
        _joint,
        DateTime(2026, 11, 23),
        -2100,
        TransactionSource.matched,
      ),
      (
        'Monoprix',
        _cc,
        DateTime(2026, 11, 21),
        -3875,
        TransactionSource.manual,
      ),
      (
        'Courses drive',
        _joint,
        DateTime(2026, 11, 17),
        -6130,
        TransactionSource.manual,
      ),
      ('Navigo', _cc, DateTime(2026, 11, 8), -8640, TransactionSource.bank),
      ('Loyer', _cc, DateTime(2026, 11, 3), -89000, TransactionSource.bank),
      ('Salaire', _cc, DateTime(2026, 11, 1), 265000, TransactionSource.bank),
      (
        'Salle de sport',
        _cc,
        DateTime(2026, 10, 31),
        -2990,
        TransactionSource.manual,
      ),
    ];
    for (final (label, account, date, cents, source) in expected) {
      expect(
        all.any(
          (t) =>
              t.label == label &&
              t.accountId == account &&
              t.date == date &&
              t.amount.cents == cents &&
              t.source == source,
        ),
        isTrue,
        reason: label,
      );
    }
  });

  test('DemoBankSource serves the same transactions as the demo database '
      'stores', () async {
    final db = await demoDatabase();
    final container = bankLinksContainer(db, ForbiddenBankSource());
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
    container.listen(bankHistoryProvider, (_, _) {});
    final items = await container.read(bankHistoryProvider.future);
    final source = DemoBankSource();

    for (final account in [_cc, _joint]) {
      final served = await source.fetchTransactions(
        account,
        DateTime(2026, 10, 1),
        DateTime(2026, 11, 27),
      );
      expect(
        served.map((b) => b.reference).toSet(),
        items
            .where((i) => i.bank.accountId == account)
            .map((i) => i.bank.reference)
            .toSet(),
        reason: account,
      );
    }
    expect((await source.linkedAccountIds()), contains(_cc));
  });
}
