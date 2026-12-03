import 'package:budget/application/providers.dart';
import 'package:budget/domain/reconciliation/reconciliation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/gap_review_setup.dart';
import '../../../helpers/gap_screen_setup.dart';
import '../../../helpers/pump_app.dart';

/// Mounts the whole app on the mockup history, with the open balance gap item
/// of the current account in Régularisation.
Future<GapHarness> _pumpAppWithGap(
  WidgetTester tester, {
  List<String> linked = const [gapAccount],
}) async {
  tester.view.physicalSize = const Size(800, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = (await tester.runAsync(() => gapHarness(linked: linked)))!;
  await tester.runAsync(
    () => h.container.read(bankSyncRepositoryProvider).replaceOpenItems([
      const BalanceGapItem(
        accountId: gapAccount,
        bankBalance: mockBankBalance,
        appBalance: mockAppBalance,
      ),
    ]),
  );
  await pumpApp(
    tester,
    database: h.db,
    overrides: [bankSourceProvider.overrideWithValue(h.source)],
  );
  await settleGap(tester);
  return h;
}

void main() {
  testWidgets('Régularisation › Écart de solde › Corriger l\'écart opens the '
      'review of the right account', (tester) async {
    final h = await _pumpAppWithGap(tester);
    await tester.tap(find.byTooltip('Synchro').last);
    await settleGap(tester);

    await tapKey(tester, 'sync.gap.$gapAccount.open');

    expect(find.text('Correction d\'écart'), findsOneWidget);
    expect(find.text('Solde app'), findsOneWidget);
    expect(find.text('2 148,62 €'), findsOneWidget);
    expect(h.source.requests.map((r) => r.accountId), everyElement(gapAccount));
    expect(h.source.requests, isNotEmpty);
  });

  testWidgets('the account sheet of a linked account offers Pointer avec la '
      'banque', (tester) async {
    await _pumpAppWithGap(tester);
    await tester.tap(find.byTooltip('Comptes'));
    await settleGap(tester);

    await tapKey(tester, 'account.edit.$gapAccount');
    expect(find.text('Pointer avec la banque'), findsOneWidget);
    await tester.ensureVisible(find.text('Pointer avec la banque'));
    await tester.tap(find.text('Pointer avec la banque'));
    await settleGap(tester);

    expect(find.text('Correction d\'écart'), findsOneWidget);
    expect(find.text('Solde banque'), findsOneWidget);
  });

  testWidgets('the account sheet of an account not linked has no Pointer '
      'avec la banque', (tester) async {
    await _pumpAppWithGap(tester, linked: const []);
    await tester.tap(find.byTooltip('Comptes'));
    await settleGap(tester);

    await tapKey(tester, 'account.edit.$gapAccount');

    expect(find.text('Modifier le compte'), findsOneWidget);
    expect(find.text('Pointer avec la banque'), findsNothing);
  });
}
