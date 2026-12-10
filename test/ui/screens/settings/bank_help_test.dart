import 'package:budget/domain/auth_browser.dart';
import 'package:budget/domain/secret_store.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/bank_access_setup.dart';
import '../../../helpers/bank_connection_setup.dart';
import '../../../helpers/fake_secret_store.dart';
import '../../../helpers/pump_app.dart';

const _root = 'https://heargo.github.io/budget/';

Future<void> _tap(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

Future<void> _openSettings(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Réglages'));
  await tester.pumpAndSettle();
}

Future<FakeAuthBrowser> _pump(
  WidgetTester tester, {
  Locale locale = const Locale('fr'),
}) async {
  final server = FakeBankServer();
  final browser = FakeAuthBrowser(server);
  await pumpApp(
    tester,
    locale: locale,
    overrides: bankConnectionOverrides(
      server: server,
      browser: browser,
      store: FakeSecretStore({SecretKeys.applicationId: testApplicationId}),
    ),
  );
  return browser;
}

Future<void> _openHelp(WidgetTester tester) async {
  await _openSettings(tester);
  await _tap(tester, const Key('settings.bankHelp'));
}

Key _done(int n) => Key('bankHelp.step.$n.done');

Future<void> _finishSteps(WidgetTester tester, int count) async {
  for (var n = 1; n <= count; n++) {
    await _tap(tester, _done(n));
  }
}

List<String> _watchClipboard(WidgetTester tester) {
  final copied = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'Clipboard.setData') {
        final args = call.arguments as Map<Object?, Object?>;
        copied.add(args['text']! as String);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return copied;
}

void main() {
  test('privacy and terms urls sit under the redirect url root', () {
    expect(bankPrivacyUrl, '${_root}privacy/');
    expect(bankTermsUrl, '${_root}terms/');
  });

  testWidgets('Réglages opens the help: step 1 open, counter at 0', (
    tester,
  ) async {
    await _pump(tester);
    await _openHelp(tester);

    expect(find.byKey(const Key('bankHelp')), findsOneWidget);
    expect(find.text('0 / 6 étapes'), findsOneWidget);
    expect(find.byKey(_done(1)), findsOneWidget);
    for (var n = 2; n <= 6; n++) {
      expect(find.byKey(Key('bankHelp.step.$n')), findsOneWidget);
      expect(find.byKey(_done(n)), findsNothing);
    }
    expect(find.text("C'est fait · étape suivante"), findsOneWidget);
  });

  testWidgets('step header unfolds one step and folds it back', (tester) async {
    await _pump(tester);
    await _openHelp(tester);

    await _tap(tester, const Key('bankHelp.step.4'));
    expect(find.byKey(_done(4)), findsOneWidget);
    expect(find.byKey(_done(1)), findsNothing);

    await _tap(tester, const Key('bankHelp.step.4'));
    expect(find.byKey(_done(4)), findsNothing);
  });

  testWidgets('done on steps 1 and 2: 2 / 6, step 3 open, others folded', (
    tester,
  ) async {
    await _pump(tester);
    await _openHelp(tester);

    await _finishSteps(tester, 2);

    expect(find.text('2 / 6 étapes'), findsOneWidget);
    expect(find.byKey(_done(3)), findsOneWidget);
    for (final n in [1, 2, 4, 5, 6]) {
      expect(find.byKey(_done(n)), findsNothing);
    }
  });

  testWidgets('the six steps done: the counter says Terminé', (tester) async {
    await _pump(tester);
    await _openHelp(tester);

    await _finishSteps(tester, 6);

    expect(find.text('Terminé'), findsOneWidget);
    expect(find.text('6 / 6 étapes'), findsNothing);
  });

  testWidgets('step 3 copies the three urls and says so', (tester) async {
    await _pump(tester);
    final copied = _watchClipboard(tester);
    await _openHelp(tester);
    await _finishSteps(tester, 2);

    await _tap(tester, const Key('bankHelp.copy.redirect'));
    expect(copied, [bankRedirectUrl]);
    expect(find.text('URL de redirection copiée'), findsOneWidget);

    await _tap(tester, const Key('bankHelp.copy.privacy'));
    expect(copied, [bankRedirectUrl, bankPrivacyUrl]);
    expect(find.textContaining('copiée'), findsOneWidget);
    expect(find.text('URL de redirection copiée'), findsNothing);

    await _tap(tester, const Key('bankHelp.copy.terms'));
    expect(copied, [bankRedirectUrl, bankPrivacyUrl, bankTermsUrl]);
    expect(find.textContaining('copiée'), findsOneWidget);
  });

  testWidgets('step 1 action opens the Control Panel in the browser', (
    tester,
  ) async {
    final browser = await _pump(tester);
    await _openHelp(tester);

    await _tap(tester, const Key('bankHelp.step.1.action'));

    expect(browser.links, [Uri.parse('https://enablebanking.com/cp')]);
  });

  for (final n in [2, 5]) {
    testWidgets('step $n action opens the bank access sheet', (tester) async {
      await _pump(tester);
      await _openHelp(tester);
      await _tap(tester, Key('bankHelp.step.$n'));

      await _tap(tester, Key('bankHelp.step.$n.action'));

      expect(find.text("Configurer l'accès bancaire"), findsOneWidget);
      expect(find.byKey(const Key('bank.appId')), findsOneWidget);
    });
  }

  testWidgets('step 6 action opens the Ajouter une banque screen', (
    tester,
  ) async {
    await _pump(tester);
    await _openHelp(tester);
    await _tap(tester, const Key('bankHelp.step.6'));

    await _tap(tester, const Key('bankHelp.step.6.action'));

    expect(find.byKey(const Key('bank.search')), findsOneWidget);
  });

  testWidgets('a « En cas de souci » question unfolds and folds', (
    tester,
  ) async {
    await _pump(tester);
    await _openHelp(tester);
    await tester.ensureVisible(find.byKey(const Key('bankHelp.faq.2')));
    await tester.pumpAndSettle();
    for (var n = 1; n <= 5; n++) {
      expect(find.byKey(Key('bankHelp.faq.$n')), findsOneWidget);
    }
    expect(find.textContaining('Ouvrir Budget'), findsNothing);

    await _tap(tester, const Key('bankHelp.faq.2'));
    expect(find.textContaining('Ouvrir Budget'), findsOneWidget);

    await _tap(tester, const Key('bankHelp.faq.2'));
    expect(find.textContaining('Ouvrir Budget'), findsNothing);
  });

  testWidgets('the bank access sheet links to the help', (tester) async {
    await _pump(tester);
    await _openSettings(tester);
    await _tap(tester, const Key('settings.bank.configure'));

    await _tap(tester, const Key('bank.help'));

    expect(find.byKey(const Key('bankHelp')), findsOneWidget);
    expect(find.text('0 / 6 étapes'), findsOneWidget);
  });

  testWidgets('reopening the help starts again at 0 / 6', (tester) async {
    await _pump(tester);
    await _openHelp(tester);
    await _finishSteps(tester, 2);
    expect(find.text('2 / 6 étapes'), findsOneWidget);

    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();
    await _tap(tester, const Key('settings.bankHelp'));

    expect(find.text('0 / 6 étapes'), findsOneWidget);
    expect(find.byKey(_done(1)), findsOneWidget);
  });

  testWidgets('texts are in English with the en locale', (tester) async {
    await _pump(tester, locale: const Locale('en'));
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await _tap(tester, const Key('settings.bankHelp'));

    expect(find.byKey(const Key('bankHelp')), findsOneWidget);
    expect(find.textContaining('0 / 6'), findsOneWidget);
    expect(find.text('0 / 6 étapes'), findsNothing);
    expect(find.text("C'est fait · étape suivante"), findsNothing);
    expect(find.text('Terminé'), findsNothing);
  });
}
