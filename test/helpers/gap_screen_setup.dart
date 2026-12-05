import 'package:budget/application/providers.dart';
import 'package:budget/domain/bank_source.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/reconciliation/reconciliation.dart';
import 'package:budget/l10n/app_localizations.dart';
import 'package:budget/ui/screens/gap/gap_screen.dart';
import 'package:budget/ui/theme/budget_theme.dart';
import 'package:budget/ui/theme/palettes.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'gap_review_setup.dart';
import 'learned_rules.dart';

/// Lets Drift's real-time work finish (a write in a transaction takes a few
/// hundred ms), then settles the frames: waits until no loading indicator is
/// shown and the texts on screen stopped changing, for at most 3 s.
Future<void> settleGap(WidgetTester tester) async {
  String snapshot() => tester
      .widgetList<Text>(find.byType(Text))
      .map((t) => t.data ?? t.textSpan?.toPlainText() ?? '')
      .join('|');
  var previous = snapshot();
  var stable = 0;
  for (var i = 0; i < 60 && stable < 8; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    final now = snapshot();
    final loading = find
        .byType(CircularProgressIndicator)
        .evaluate()
        .isNotEmpty;
    stable = (now == previous && !loading) ? stable + 1 : 0;
    previous = now;
  }
  await tester.pumpAndSettle();
}

/// Mounts [GapScreen] on the current account, over the mockup history:
/// the bank transaction b10 (Picard) was settled at sync.
Future<GapHarness> pumpGapScreen(
  WidgetTester tester, {
  bool expired = false,
  bool settle = true,
  List<String> deleteEntries = const [],
  List<Transaction> extraEntries = const [],
  List<BankTransaction> extraBank = const [],
  List<LearnedRule> rules = const [],
  BankSource? bank,
  Locale locale = const Locale('fr'),
}) async {
  tester.view.physicalSize = const Size(800, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = (await tester.runAsync(
    () => gapHarness(
      expired: expired,
      extraEntries: extraEntries,
      extraBank: extraBank,
    ),
  ))!;
  await tester.runAsync(() async {
    final sync = h.container.read(bankSyncRepositoryProvider);
    final b10 = mockupBankTx('b10');
    await sync.importNew([b10]);
    await sync.settle(b10);
    for (final rule in rules) {
      await insertRule(h.db, rule);
    }
    for (final id in deleteEntries) {
      await h.container.read(transactionRepositoryProvider).delete(id);
    }
  });
  // Unmount before the database closes (tear-downs run last-first).
  addTearDown(() => tester.pumpWidget(const SizedBox()));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(h.db),
        clockProvider.overrideWithValue(FixedClock(DateTime(2026, 11, 27))),
        bankSourceProvider.overrideWithValue(bank ?? h.source),
      ],
      child: MaterialApp(
        theme: BudgetTheme.of(Palettes.pastel),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: const GapScreen(accountId: gapAccount),
      ),
    ),
  );
  if (settle) await settleGap(tester);
  return h;
}

/// All the text shown inside the widget keyed [key], joined by spaces.
String textOf(WidgetTester tester, String key) => tester
    .widgetList<Text>(
      find.descendant(of: find.byKey(Key(key)), matching: find.byType(Text)),
    )
    .map((t) => t.data ?? t.textSpan?.toPlainText() ?? '')
    .join(' ');

Future<void> tapKey(WidgetTester tester, String key) async {
  final finder = find.byKey(Key(key));
  expect(finder, findsOneWidget);
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await settleGap(tester);
}

Finder inRow(String rowKey, Finder matching) =>
    find.descendant(of: find.byKey(Key('gap.row.$rowKey')), matching: matching);
