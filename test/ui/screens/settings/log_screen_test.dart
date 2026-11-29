import 'package:budget/application/app_log.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/domain/log_entry.dart';
import 'package:budget/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fake_file_gateway.dart';
import '../../../helpers/pump_app.dart';

Future<FakeFileGateway> _openJournal(WidgetTester tester) async {
  final gateway = FakeFileGateway();
  await pumpApp(
    tester,
    overrides: [fileGatewayProvider.overrideWithValue(gateway)],
  );
  final container = ProviderScope.containerOf(
    tester.element(find.byType(BudgetApp)),
  );
  final log = container.read(appLogProvider);
  await tester.runAsync(() async {
    await log.info(LogCategory.app, 'Journal line one');
    await log.warning(LogCategory.http, 'Journal line two');
    await log.error(LogCategory.sync, 'Journal line three');
  });
  await tester.tap(find.byTooltip('Réglages'));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byKey(const Key('settings.log')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('settings.log')));
  await tester.pumpAndSettle();
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
  return gateway;
}

Future<void> _tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the journal lists the entries, the newest first, with their '
      'level and time', (tester) async {
    await _openJournal(tester);

    expect(find.text('Journal line one'), findsOneWidget);
    expect(find.text('Journal line two'), findsOneWidget);
    expect(find.text('Journal line three'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Journal line three')).dy,
      lessThan(tester.getTopLeft(find.text('Journal line one')).dy),
    );
    expect(find.text('Erreur'), findsWidgets);
    expect(find.text('Avertissement'), findsWidgets);
    expect(find.textContaining('10:00'), findsWidgets);
  });

  testWidgets('"Exporter" saves one text file holding every entry', (
    tester,
  ) async {
    final gateway = await _openJournal(tester);

    await _tapAndSettle(tester, find.byKey(const Key('log.export')));

    expect(gateway.saved, hasLength(1));
    final file = gateway.saved.single;
    expect(file.suggestedName, 'budget-journal-2026-11-27.txt');
    expect(file.mimeType, 'text/plain');
    final text = String.fromCharCodes(file.bytes);
    expect(text, contains('Journal line one'));
    expect(text, contains('Journal line two'));
    expect(text, contains('Journal line three'));
  });

  testWidgets('"Effacer" asks first: cancelling keeps the entries', (
    tester,
  ) async {
    await _openJournal(tester);

    await _tapAndSettle(tester, find.byKey(const Key('log.clear')));
    expect(find.text('Annuler'), findsOneWidget);
    await _tapAndSettle(tester, find.text('Annuler'));

    expect(find.text('Journal line one'), findsOneWidget);
  });

  testWidgets('"Effacer" confirmed empties the journal', (tester) async {
    await _openJournal(tester);

    await _tapAndSettle(tester, find.byKey(const Key('log.clear')));
    await _tapAndSettle(tester, find.byKey(const Key('log.clear.confirm')));

    expect(find.text('Journal line one'), findsNothing);
    expect(find.text('Journal line two'), findsNothing);
    expect(find.text('Journal line three'), findsNothing);
  });
}
