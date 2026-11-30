import 'package:budget/application/dashboard/account_filter.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/history.dart';
import 'package:budget/data/repositories/drift_category_repository.dart';
import 'package:budget/data/repositories/drift_transaction_repository.dart';
import 'package:budget/domain/forecast/account_filter.dart';
import 'package:budget/domain/model/category.dart';
import 'package:budget/domain/model/color_ref.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/ui/theme/palettes.dart';
import 'package:budget/ui/widgets/category_icons.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

// Contract of the Statistics conformity ticket (default Pastel palette):
//  - account chips under the tabs, on the four tabs, an AccountPill each:
//    Key('stats.accountChip.all') "Tous les comptes" and
//    Key('stats.accountChip.<account id>') with the short name. Selected =
//    the Material under it is `ink`, otherwise `card`. They drive
//    accountFilterProvider (shared with the home).
//  - "vs" tiles (Key('stats.vsAverage'), Key('stats.vsLastYear')): their
//    first DecoratedBox is `card` (white).
//  - "Dépenses par jour": bar i (0 = 21 Nov ... 6 = 27 Nov, today) is a
//    DecoratedBox Key('stats.daily.bar.<i>'), 14 dp wide, fully rounded
//    (radius >= 7), `ink` (today: `accent`); its track is a DecoratedBox
//    Key('stats.daily.track.<i>') of `card` at about 60 % alpha; the value
//    above it is Key('stats.daily.bar.<i>.value') (rounded amount, absent
//    for 0 EUR); subtitle "7 derniers jours".
//  - Catégories list: ONE DecoratedBox Key('stats.categoryList') (`card`)
//    holding a Key('stats.categoryRow.<category id>') per active expense
//    category (0 EUR included, incomes excluded). In a row: icon circle
//    Key('...<id>.icon') (DecoratedBox, category colour) holding the
//    category's Icon; pill Key('...<id>.delta') "+11 % vs oct." (fill a3 if
//    up, a2 if down, bg if 0 %); gauge track Key('...<id>.gauge') (height 6,
//    `line`) holding a fill Key('...<id>.gaugeFill') (`ink`); budget line
//    "Budget 650 € · reste 123,10 €".
//  - Saison: title "Habitudes annuelles détectées"; tiles
//    Key('stats.nextMonth.forecast') "Décembre prévu" and
//    Key('stats.nextMonth.lastYear') "Décembre 2025" (`card`); habits in ONE
//    DecoratedBox Key('stats.season.habitList') (`card`); habit row: icon
//    circle Key('stats.season.habit.<key>.icon') (`a3`), a single Text
//    "Black Friday · ~120 €"; the deleted row and Key('stats.season.note')
//    (the explanation, below the card). Without habit:
//    Key('stats.season.noHabits') "Aucune habitude détectée pour l'instant".
//  - Tendance: Key('stats.trend.explain') card (`card`), title 11 / #66666E,
//    body 13 / w500 / `ink`.
const _p = Palettes.pastel;

Future<AppDatabase> _historyDb(WidgetTester tester) async =>
    (await tester.runAsync(() async {
      final db = AppDatabase(NativeDatabase.memory());
      await seedDemoWithHistory(db);
      return db;
    }))!;

/// Demo data plus: Oct groceries 1000,00 (Nov 526,90: down), Oct housing
/// 800,00 (Nov 890,00: up), a custom category "Cadeaux" with 12,00 in Oct
/// and in Nov (0 %).
Future<AppDatabase> _deltaDb(WidgetTester tester) async =>
    (await tester.runAsync(() async {
      final db = AppDatabase(NativeDatabase.memory());
      await seedDemoWithHistory(db);
      await DriftCategoryRepository(db).upsert(
        const Category(
          id: 'cat-gifts',
          type: CategoryType.expense,
          name: 'Cadeaux',
          iconId: 'dots',
          colorRef: ColorRef.palette(9),
          archived: false,
        ),
      );
      final repo = DriftTransactionRepository(db);
      for (final (id, date, cents, cat) in [
        ('oct-groceries', DateTime(2026, 10, 9), 100000, 'cat-groceries'),
        ('oct-housing', DateTime(2026, 10, 3), 80000, 'cat-housing'),
        ('oct-gifts', DateTime(2026, 10, 9), 1200, 'cat-gifts'),
        ('nov-gifts', DateTime(2026, 11, 20), 1200, 'cat-gifts'),
      ]) {
        await repo.add(
          Transaction(
            id: id,
            accountId: 'acc-current',
            date: date,
            amount: Money(-cents),
            categoryId: cat,
            label: id,
            source: TransactionSource.bank,
          ),
        );
      }
      return db;
    }))!;

void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 500)),
  );
  await tester.pumpAndSettle();
}

Future<void> _open(WidgetTester tester, String tab) async {
  await tester.tap(find.byTooltip('Statistiques'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(tab));
  await _settle(tester);
}

String _text(WidgetTester tester, String key) {
  final texts = find.descendant(
    of: find.byKey(Key(key)),
    matching: find.byType(Text),
    matchRoot: true,
  );
  return [for (final w in tester.widgetList<Text>(texts)) w.data ?? '']
      .join('|')
      .replaceAll(RegExp('[\\u00a0\\u202f]'), ' ');
}

/// Fill colour of the keyed widget (itself or its first DecoratedBox).
Color? _fill(WidgetTester tester, String key) {
  final f = find.byKey(Key(key));
  expect(f, findsOneWidget, reason: key);
  final w = tester.widget(f);
  final box = w is DecoratedBox
      ? w
      : tester.widget<DecoratedBox>(
          find.descendant(of: f, matching: find.byType(DecoratedBox)).first,
        );
  return (box.decoration as BoxDecoration).color;
}

Color _materialColor(WidgetTester tester, String key) => tester
    .widget<Material>(
      find
          .descendant(of: find.byKey(Key(key)), matching: find.byType(Material))
          .first,
    )
    .color!;

void main() {
  group('account chips', () {
    const chips = {
      'all': 'Tous les comptes',
      'acc-current': 'Courant',
      'acc-joint': 'Joint',
      'acc-savings': 'Livret',
    };

    for (final tab in ['Évolution', 'Catégories', 'Saison', 'Tendance']) {
      testWidgets('the four chips are under the tabs: $tab', (tester) async {
        _tall(tester);
        await pumpApp(tester, database: await _historyDb(tester));
        await _open(tester, tab);

        chips.forEach((id, label) {
          expect(
            find.descendant(
              of: find.byKey(Key('stats.accountChip.$id')),
              matching: find.text(label),
            ),
            findsOneWidget,
            reason: '$tab $id',
          );
        });
        expect(
          tester.getTopLeft(find.byKey(const Key('stats.accountChip.all'))).dy,
          greaterThan(tester.getTopLeft(find.text(tab).first).dy),
        );
      });
    }

    testWidgets('"Tous les comptes" starts selected; Joint selects itself and '
        'sets the filter shared with the home', (tester) async {
      _tall(tester);
      await pumpApp(tester, database: await _historyDb(tester));
      await _open(tester, 'Évolution');

      expect(_materialColor(tester, 'stats.accountChip.all'), _p.ink);
      expect(_materialColor(tester, 'stats.accountChip.acc-joint'), _p.card);

      await tester.tap(find.byKey(const Key('stats.accountChip.acc-joint')));
      await tester.pumpAndSettle();

      expect(_materialColor(tester, 'stats.accountChip.acc-joint'), _p.ink);
      expect(_materialColor(tester, 'stats.accountChip.all'), _p.card);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp)),
      );
      expect(
        container.read(accountFilterProvider),
        const AccountFilter.account('acc-joint'),
      );
      expect(find.text('Compte joint · nov. 2026'), findsOneWidget);
    });

    testWidgets('Joint filters the Evolution total (310 EUR)', (tester) async {
      _tall(tester);
      await pumpApp(tester, database: await _historyDb(tester));
      await _open(tester, 'Évolution');
      expect(_text(tester, 'chart.legend'), contains('Ce mois|2 043 €'));

      await tester.tap(find.byKey(const Key('stats.accountChip.acc-joint')));
      await tester.pumpAndSettle();

      expect(_text(tester, 'chart.legend'), contains('Ce mois|310 €'));
    });

    testWidgets('Joint filters the donut total (310 EUR)', (tester) async {
      _tall(tester);
      await pumpApp(tester, database: await _historyDb(tester));
      await _open(tester, 'Catégories');
      expect(_text(tester, 'stats.categories.total'), contains('2 043 €'));

      await tester.tap(find.byKey(const Key('stats.accountChip.acc-joint')));
      await tester.pumpAndSettle();

      expect(_text(tester, 'stats.categories.total'), contains('310 €'));
    });

    testWidgets('a filter chosen on the home is selected on arrival', (
      tester,
    ) async {
      _tall(tester);
      await pumpApp(tester, database: await _historyDb(tester));
      await tester.tap(find.text('Joint'));
      await tester.pumpAndSettle();

      await _open(tester, 'Catégories');

      expect(_materialColor(tester, 'stats.accountChip.acc-joint'), _p.ink);
    });
  });

  group('Evolution', () {
    testWidgets('the two "vs" tiles are white', (tester) async {
      _tall(tester);
      await pumpApp(tester, database: await _historyDb(tester));
      await _open(tester, 'Évolution');

      expect(_fill(tester, 'stats.vsAverage'), _p.card);
      expect(_fill(tester, 'stats.vsLastYear'), _p.card);
    });

    testWidgets('"Dépenses par jour": subtitle "7 derniers jours"', (
      tester,
    ) async {
      _tall(tester);
      await pumpApp(tester, database: await _historyDb(tester));
      await _open(tester, 'Évolution');

      expect(find.text('7 derniers jours'), findsOneWidget);
    });

    testWidgets('daily bars are 14 dp pills on a light track', (tester) async {
      _tall(tester);
      await pumpApp(tester, database: await _historyDb(tester));
      await _open(tester, 'Évolution');

      for (var i = 0; i < 7; i++) {
        final bar = find.byKey(Key('stats.daily.bar.$i'));
        expect(bar, findsOneWidget, reason: 'bar $i');
        expect(tester.getSize(bar).width, 14, reason: 'bar $i');
        final radius =
            ((tester.widget<DecoratedBox>(bar).decoration as BoxDecoration)
                        .borderRadius!
                    as BorderRadius)
                .topLeft
                .x;
        expect(radius, greaterThanOrEqualTo(7), reason: 'bar $i');
        final track = _fill(tester, 'stats.daily.track.$i')!;
        expect(track.toARGB32() & 0xFFFFFF, 0xFFFFFF, reason: 'track $i');
        expect(track.a, closeTo(0.6, 0.06), reason: 'track $i');
      }
      expect(
        tester.getSize(find.byKey(const Key('stats.daily.track.0'))).width,
        14,
      );
    });

    testWidgets('bars are ink, today (27 Nov) is accent; the value of a day '
        'sits above its bar', (tester) async {
      _tall(tester);
      await pumpApp(tester, database: await _historyDb(tester));
      await _open(tester, 'Évolution');

      for (var i = 0; i < 6; i++) {
        expect(_fill(tester, 'stats.daily.bar.$i'), _p.ink, reason: 'bar $i');
      }
      expect(_fill(tester, 'stats.daily.bar.6'), _p.accent);
      // 22 Nov: 12,80 EUR; 26 Nov: 23,40 EUR; 27 Nov: 4,20 EUR.
      expect(_text(tester, 'stats.daily.bar.1.value'), '13 €');
      expect(_text(tester, 'stats.daily.bar.5.value'), '23 €');
      expect(_text(tester, 'stats.daily.bar.6.value'), '4 €');
      expect(find.byKey(const Key('stats.daily.bar.0.value')), findsNothing);
      expect(
        tester
            .getBottomLeft(find.byKey(const Key('stats.daily.bar.5.value')))
            .dy,
        lessThanOrEqualTo(
          tester.getTopLeft(find.byKey(const Key('stats.daily.bar.5'))).dy,
        ),
      );
    });
  });

  group('Catégories', () {
    Future<void> pump(WidgetTester tester) async {
      _tall(tester);
      await pumpApp(tester, database: await _deltaDb(tester));
      await _open(tester, 'Catégories');
    }

    testWidgets('one white card holds every active expense category, '
        'including those at 0 EUR, and no income', (tester) async {
      await pump(tester);

      expect(_fill(tester, 'stats.categoryList'), _p.card);
      final list = find.byKey(const Key('stats.categoryList'));
      for (final id in [
        'groceries',
        'housing',
        'transport',
        'restaurants',
        'leisure',
        'subscriptions',
        'health',
        'misc',
      ]) {
        expect(
          find.descendant(
            of: list,
            matching: find.byKey(Key('stats.categoryRow.cat-$id')),
          ),
          findsOneWidget,
          reason: id,
        );
      }
      expect(find.byKey(const Key('stats.categoryRow.cat-gifts')), findsOne);
      expect(
        find.byKey(const Key('stats.categoryRow.cat-salary')),
        findsNothing,
      );
      // Divers: no November spending.
      expect(
        _text(tester, 'stats.categoryRow.cat-misc'),
        allOf(contains('Divers'), contains('0,00 €')),
      );
      expect(
        _text(tester, 'stats.categoryRow.cat-misc'),
        contains('Budget 100,00 € · reste 100,00 €'),
      );
    });

    testWidgets('a row shows the category icon in a circle of its colour', (
      tester,
    ) async {
      await pump(tester);

      expect(
        find.descendant(
          of: find.byKey(const Key('stats.categoryRow.cat-housing.icon')),
          matching: find.byIcon(categoryIcon('home')),
        ),
        findsOneWidget,
      );
      expect(
        _fill(tester, 'stats.categoryRow.cat-housing.icon'),
        _p.categoryColors[1],
      );
    });

    testWidgets('the evolution pill reads "+11 % vs oct." on a rise (a3)', (
      tester,
    ) async {
      await pump(tester);

      expect(
        _text(tester, 'stats.categoryRow.cat-housing.delta'),
        matches(RegExp(r'\+11\s?% vs oct\.')),
      );
      expect(_fill(tester, 'stats.categoryRow.cat-housing.delta'), _p.a3);
    });

    testWidgets('the pill is a2 on a drop and bg at 0 %', (tester) async {
      await pump(tester);

      // 526,90 vs 1000,00: -47 %.
      expect(
        _text(tester, 'stats.categoryRow.cat-groceries.delta'),
        matches(RegExp(r'[−-]47\s?% vs oct\.')),
      );
      expect(_fill(tester, 'stats.categoryRow.cat-groceries.delta'), _p.a2);
      expect(
        _text(tester, 'stats.categoryRow.cat-gifts.delta'),
        matches(RegExp(r'0\s?% vs oct\.')),
      );
      expect(_fill(tester, 'stats.categoryRow.cat-gifts.delta'), _p.bg);
    });

    testWidgets('the gauge is 6 dp high with a line track and an ink fill', (
      tester,
    ) async {
      await pump(tester);

      final track = find.byKey(
        const Key('stats.categoryRow.cat-housing.gauge'),
      );
      expect(tester.getSize(track).height, 6);
      expect(_fill(tester, 'stats.categoryRow.cat-housing.gauge'), _p.line);
      expect(_fill(tester, 'stats.categoryRow.cat-housing.gaugeFill'), _p.ink);
      // 890 of 900: nearly full; 526,90 of 650: about 81 %.
      final width = tester.getSize(track).width;
      final fill = tester.getSize(
        find.byKey(const Key('stats.categoryRow.cat-groceries.gaugeFill')),
      );
      expect(fill.width / width, closeTo(0.81, 0.02));
    });

    testWidgets('the budget line reads "Budget 650 € · reste 123,10 €"', (
      tester,
    ) async {
      await pump(tester);

      expect(
        _text(tester, 'stats.categoryRow.cat-groceries'),
        matches(RegExp(r'Budget 650(,00)? € · reste 123,10 €')),
      );
    });
  });

  group('Saison', () {
    testWidgets('the section is titled "Habitudes annuelles détectées"', (
      tester,
    ) async {
      _tall(tester);
      await pumpApp(tester, database: await _historyDb(tester));
      await _open(tester, 'Saison');

      expect(find.text('Habitudes annuelles détectées'), findsOneWidget);
      expect(find.text('Habitudes annuelles'), findsNothing);
    });

    testWidgets('two white tiles show December forecast and December 2025', (
      tester,
    ) async {
      _tall(tester);
      await pumpApp(tester, database: await _historyDb(tester));
      await _open(tester, 'Saison');

      expect(_fill(tester, 'stats.nextMonth.forecast'), _p.card);
      expect(_fill(tester, 'stats.nextMonth.lastYear'), _p.card);
      expect(
        _text(tester, 'stats.nextMonth.forecast'),
        contains('Décembre prévu'),
      );
      expect(
        _text(tester, 'stats.nextMonth.forecast'),
        matches(RegExp(r'\|\d[\d ]* €$')),
      );
      expect(
        _text(tester, 'stats.nextMonth.lastYear'),
        'Décembre 2025|1 340 €',
      );
    });

    testWidgets('habits are rows of one white card: calendar circle a3, '
        '"Black Friday · ~120 €", window and account', (tester) async {
      _tall(tester);
      await pumpApp(tester, database: await _historyDb(tester));
      await _open(tester, 'Saison');

      expect(_fill(tester, 'stats.season.habitList'), _p.card);
      final list = find.byKey(const Key('stats.season.habitList'));
      for (final k in ['cat:cat-misc@11', 'cat:cat-leisure@2']) {
        expect(
          find.descendant(
            of: list,
            matching: find.byKey(Key('stats.season.habit.$k')),
          ),
          findsOneWidget,
          reason: k,
        );
      }
      const bf = 'stats.season.habit.cat:cat-misc@11';
      expect(_fill(tester, '$bf.icon'), _p.a3);
      expect(
        find.descendant(
          of: find.byKey(const Key('$bf.icon')),
          matching: find.byIcon(Icons.calendar_today_rounded),
        ),
        findsOneWidget,
      );
      expect(_text(tester, bf), contains('Black Friday · ~120 €'));
      expect(_text(tester, bf), matches(RegExp(r'\d+–\d+ nov\. · Courant')));
      expect(_text(tester, bf), contains('2024 : 115 € · 2025 : 125 €'));
    });

    testWidgets('the explanation note sits below the card', (tester) async {
      _tall(tester);
      await pumpApp(tester, database: await _historyDb(tester));
      await _open(tester, 'Saison');

      final note = find.byKey(const Key('stats.season.note'));
      expect(
        _text(tester, 'stats.season.note'),
        startsWith('Repérées automatiquement quand une dépense similaire'),
      );
      expect(
        tester.getTopLeft(note).dy,
        greaterThanOrEqualTo(
          tester
              .getBottomLeft(find.byKey(const Key('stats.season.habitList')))
              .dy,
        ),
      );
      final style = tester
          .widget<Text>(
            find.descendant(of: note, matching: find.byType(Text)).first,
          )
          .style!;
      expect(style.fontSize, 11);
      expect(style.color, const Color(0xFF55555D));
    });

    testWidgets('a deleted habit shows "1 habitude supprimée" inside the '
        'card', (tester) async {
      _tall(tester);
      await pumpApp(tester, database: await _historyDb(tester));
      await _open(tester, 'Saison');

      await tester.tap(find.byKey(const Key('habit.cat:cat-misc@11.delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Supprimer'));
      await _settle(tester);

      expect(
        find.descendant(
          of: find.byKey(const Key('stats.season.habitList')),
          matching: find.text('1 habitude supprimée'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('without history the message stays and the habits section '
        'says there is none', (tester) async {
      _tall(tester);
      await pumpApp(tester);
      await _open(tester, 'Saison');

      expect(find.byKey(const Key('stats.season.noHistory')), findsOneWidget);
      expect(find.text('Habitudes annuelles détectées'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('stats.season.noHabits')),
          matching: find.text('Aucune habitude détectée pour l\'instant'),
        ),
        findsOneWidget,
      );
    });
  });

  group('Tendance', () {
    const body =
        'Dépenses déjà passées + moyenne journalière des dépenses variables '
        '(3 derniers mois) × jours restants × coefficient saisonnier du mois '
        '(mêmes mois des années précédentes) + habitudes annuelles détectées '
        '+ prélèvements et virements programmés.';

    testWidgets('the explanation card is white, small grey title, ink body', (
      tester,
    ) async {
      _tall(tester);
      await pumpApp(tester, database: await _historyDb(tester));
      await _open(tester, 'Tendance');

      expect(_fill(tester, 'stats.trend.explain'), _p.card);
      final title = tester.widget<Text>(
        find.text('Comment est calculée la prévision ?'),
      );
      expect(title.style!.fontSize, 11);
      expect(title.style!.color, const Color(0xFF66666E));
      expect(title.style!.fontWeight, isNot(FontWeight.bold));
      final text = tester.widget<Text>(find.text(body));
      expect(text.style!.fontSize, 13);
      expect(text.style!.fontWeight, FontWeight.w500);
      expect(text.style!.color, _p.ink);
    });
  });
}
