import 'package:budget/application/providers.dart';
import 'package:budget/ui/theme/palettes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/bank_access_setup.dart';
import '../../../helpers/enable_banking_sync_setup.dart';
import '../../../helpers/fake_certificate_sharer.dart';
import '../../../helpers/pump_app.dart';
import '../../../helpers/sync_setup.dart';

// Literal amounts: U+00A0 precedes the euro sign, U+2212 is the minus.
const _accessLine =
    "Auto chaque jour à 06:00 et au lancement si > 24 h · accès valide jusqu'au "
    '26 mai 2027';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

/// Opens Régularisation at 390 dp on the five-cases database. [synced]:
/// already synced once (five open items) or never. [bankAccess]: a connected
/// bank access valid until 26 May 2027.
Future<void> _open(
  WidgetTester tester, {
  bool synced = true,
  bool bankAccess = false,
}) async {
  tester.view.physicalSize = const Size(390, 3600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final source = fiveCasesSource();
  final db = (await tester.runAsync(
    () => synced ? syncedDemoDatabase(source: source) : demoDatabase(),
  ))!;
  await pumpApp(
    tester,
    database: db,
    overrides: [
      bankSourceProvider.overrideWithValue(source),
      if (bankAccess)
        ...bankAccessOverrides(
          key: testBankingKey(),
          store: connectedStore(validUntil: '2027-05-26T10:00:00Z'),
          sharer: FakeCertificateSharer(),
        ),
    ],
  );
  await _settle(tester);
  await tester.tap(find.byTooltip('Synchro').last);
  await _settle(tester);
}

Palette _palette(WidgetTester tester) =>
    tester.element(find.text('Régularisation')).palette;

/// The fill painted behind [of]: the nearest ancestor with a solid colour.
Color? _fill(WidgetTester tester, Finder of) {
  for (final w in tester.widgetList(
    find.ancestor(
      of: of,
      matching: find.byWidgetPredicate(
        (w) => w is DecoratedBox || w is Material,
      ),
    ),
  )) {
    if (w is DecoratedBox) {
      final d = w.decoration;
      if (d is BoxDecoration && d.color != null) return d.color;
    } else if (w is Material && w.color != null) {
      return w.color;
    }
  }
  return null;
}

/// The nearest [DecoratedBox] ancestor of [of] filled with [color].
Finder _boxOf(Finder of, Color color) => find.ancestor(
  of: of,
  matching: find.byWidgetPredicate(
    (w) =>
        w is DecoratedBox &&
        w.decoration is BoxDecoration &&
        (w.decoration as BoxDecoration).color == color,
  ),
);

Finder _in(String key, Finder matching) =>
    find.descendant(of: find.byKey(Key(key)), matching: matching);

bool _isMono(TextStyle? s) {
  final names = [
    s?.fontFamily,
    ...?s?.fontFamilyFallback,
  ].whereType<String>().map((n) => n.toLowerCase());
  return names.any((n) => n.contains('mono') || n.contains('courier'));
}

void main() {
  testWidgets('the title fits on one line at 390 dp, under the back button '
      'and the status pill', (tester) async {
    await _open(tester);

    final title = find.text('Régularisation');
    expect(tester.getSize(title).height, lessThan(50));
    final back = tester.getRect(find.byKey(const Key('sync.back')));
    final status = tester.getRect(find.byKey(const Key('sync.status')));
    final settings = tester.getRect(find.byKey(const Key('sync.settings')));
    expect(back.bottom, lessThanOrEqualTo(tester.getTopLeft(title).dy));
    expect(status.bottom, lessThanOrEqualTo(tester.getTopLeft(title).dy));
    expect(back.left, lessThan(status.left));
    expect(status.right, lessThanOrEqualTo(settings.left));
    expect((back.center.dy - status.center.dy).abs(), lessThan(4));
  });

  testWidgets('the back button returns to the home tab', (tester) async {
    await _open(tester);

    expect(find.byTooltip('Retour'), findsOneWidget);
    await tester.tap(find.byKey(const Key('sync.back')));
    await tester.pumpAndSettle();

    expect(find.text('Dépenses du mois'), findsOneWidget);
  });

  testWidgets(
    'the status pill: "5 à vérifier" on a3, "Tout est à jour" on a2',
    (tester) async {
      await _open(tester);
      final p = _palette(tester);

      expect(_in('sync.status', find.text('5 à vérifier')), findsOneWidget);
      expect(_fill(tester, find.text('5 à vérifier')), p.a3);

      for (final action in [
        'Ajouter',
        'Corriger à 54,00 €',
        'Lier',
        'Lier en virement',
        'Payé en espèces',
      ]) {
        await tester.tap(find.text(action));
        await _settle(tester);
      }

      expect(_in('sync.status', find.text('Tout est à jour')), findsOneWidget);
      expect(_fill(tester, find.text('Tout est à jour')), p.a2);
    },
  );

  testWidgets('the header shows "Open banking · 3 comptes" with the real '
      'last sync and a bank icon on an a2 circle', (tester) async {
    await _open(tester);
    final p = _palette(tester);

    expect(
      _in('sync.header', find.text('Open banking · 3 comptes')),
      findsOneWidget,
    );
    expect(
      _in('sync.header', find.text("Dernière synchro aujourd'hui 10:00")),
      findsOneWidget,
    );
    expect(find.text('Source : banque (Enable Banking)'), findsNothing);
    final icon = _in('sync.header', find.byIcon(Icons.account_balance_rounded));
    expect(icon, findsOneWidget);
    expect(_fill(tester, icon), p.a2);
    expect(tester.getSize(_boxOf(icon, p.a2).first), const Size(40, 40));
    final name = tester.widget<Text>(find.text('Open banking · 3 comptes'));
    expect(name.style?.fontSize, 14);
    expect(name.style?.fontWeight, FontWeight.w600);
  });

  testWidgets('never synced: the header says so', (tester) async {
    await _open(tester, synced: false);

    expect(
      _in('sync.header', find.text('Open banking · 3 comptes')),
      findsOneWidget,
    );
    expect(_in('sync.header', find.text('Jamais synchronisé')), findsOneWidget);
    expect(find.textContaining('accès valide jusqu'), findsNothing);
  });

  testWidgets('the figure tiles are left-aligned on bg, value 20 / label 10', (
    tester,
  ) async {
    await _open(tester);
    final p = _palette(tester);

    for (final (label, value) in [
      ('Rapprochées auto', '2'),
      ('À vérifier', '5'),
      ('Règles', '0'),
    ]) {
      final tile = _boxOf(find.text(label), p.bg).first;
      final left = tester.getTopLeft(tile).dx;
      final valueText = find.descendant(of: tile, matching: find.text(value));
      expect(valueText, findsOneWidget, reason: label);
      expect(tester.getTopLeft(valueText).dx - left, lessThanOrEqualTo(16));
      expect(
        tester.getTopLeft(valueText).dx,
        tester.getTopLeft(find.text(label)).dx,
        reason: label,
      );
      expect(
        tester.getTopLeft(valueText).dy,
        lessThan(tester.getTopLeft(find.text(label)).dy),
      );
      final v = tester.widget<Text>(valueText).style;
      expect(v?.fontSize, 20, reason: label);
      expect(v?.fontWeight, FontWeight.w600, reason: label);
      expect(tester.widget<Text>(find.text(label)).style?.fontSize, 10);
    }
  });

  testWidgets('"Synchroniser maintenant" is a full-width a2 pill with a sync '
      'icon', (tester) async {
    await _open(tester);
    final p = _palette(tester);

    final label = find.text('Synchroniser maintenant');
    expect(_fill(tester, label), p.a2);
    final button = find.ancestor(
      of: label,
      matching: find.bySubtype<ButtonStyleButton>(),
    );
    expect(
      find.descendant(of: button, matching: find.byIcon(Icons.sync_rounded)),
      findsOneWidget,
    );
    final header = tester.getRect(find.byKey(const Key('sync.header')));
    final rect = tester.getRect(button);
    expect(rect.height, 48);
    expect(rect.width, greaterThan(header.width - 48));
  });

  testWidgets('with a connected bank, the line under the button gives the '
      'access expiry', (tester) async {
    await _open(tester, bankAccess: true);

    final line = find.text(_accessLine);
    expect(line, findsOneWidget);
    final text = tester.widget<Text>(line);
    expect(text.style?.fontSize, 10);
    expect(text.textAlign, TextAlign.center);
    expect(
      tester.getTopLeft(line).dy,
      greaterThan(
        tester.getBottomLeft(find.text('Synchroniser maintenant')).dy,
      ),
    );
  });

  testWidgets('each item card has its type pill, date · account on the right '
      'and two buttons', (tester) async {
    await _open(tester);
    final p = _palette(tester);

    for (final (kind, label, color, date) in [
      ('new', 'Nouvelle transaction', p.a3, '26 nov. · Courant'),
      ('mismatch', 'Écart de montant', p.a1, '25 nov. · Courant'),
      ('label', 'Libellé à lier', p.a2, '24 nov. · Courant'),
      ('transfer', 'Virement interne', p.a2, '26 nov. · Courant'),
      ('missing', 'Saisie non trouvée', p.a1, '20 nov. · Courant'),
    ]) {
      final key = 'sync.item.$kind';
      expect(find.byKey(Key(key)), findsOneWidget, reason: kind);
      final pill = _in(key, find.text(label));
      expect(pill, findsOneWidget, reason: kind);
      expect(_fill(tester, pill), color, reason: kind);
      final when = _in(key, find.text(date));
      expect(when, findsOneWidget, reason: kind);
      final card = tester.getRect(find.byKey(Key(key)));
      expect(tester.getTopRight(when).dx, greaterThan(card.right - 24));
      expect(
        tester.getTopLeft(when).dx,
        greaterThan(tester.getTopRight(pill).dx),
      );
      final buttons = find.descendant(
        of: find.byKey(Key(key)),
        matching: find.bySubtype<ButtonStyleButton>(),
      );
      expect(buttons, findsNWidgets(2), reason: kind);
      for (final b in buttons.evaluate()) {
        expect(tester.getSize(find.byWidget(b.widget)).height, 44);
      }
    }
  });

  testWidgets('the mismatch card: BANQUE and SAISIE rows on bg radius 12, '
      'monospaced bank label, ink primary button and outlined secondary', (
    tester,
  ) async {
    await _open(tester);
    final p = _palette(tester);
    const key = 'sync.item.mismatch';

    final bank = _boxOf(_in(key, find.text('BANQUE')), p.bg).first;
    final entry = _boxOf(_in(key, find.text('SAISIE')), p.bg).first;
    for (final row in [bank, entry]) {
      final deco =
          (tester.widget<DecoratedBox>(row).decoration) as BoxDecoration;
      expect(deco.borderRadius, BorderRadius.circular(12));
    }
    expect(
      find.descendant(
        of: bank,
        matching: find.text('CB SUMUP *LE PETIT BIS 25/11'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: bank, matching: find.text('−54,00 €')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: entry, matching: find.text('Le Petit Bis')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: entry, matching: find.text('−45,00 €')),
      findsOneWidget,
    );
    expect(
      _isMono(
        tester.widget<Text>(find.text('CB SUMUP *LE PETIT BIS 25/11')).style,
      ),
      isTrue,
    );
    expect(
      _isMono(tester.widget<Text>(find.text('Le Petit Bis')).style),
      isFalse,
    );

    final primary = _in(key, find.text('Corriger à 54,00 €'));
    final secondary = _in(key, find.text('Garder ma saisie'));
    expect(_fill(tester, primary), p.ink);
    expect(_fill(tester, secondary), isNot(p.ink));
    expect(
      find.descendant(
        of: find.byKey(const Key(key)),
        matching: find.byType(OutlinedButton),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the internal transfer card shows two BANQUE rows', (
    tester,
  ) async {
    await _open(tester);

    expect(_in('sync.item.transfer', find.text('BANQUE')), findsNWidgets(2));
    expect(_in('sync.item.new', find.text('SAISIE')), findsNothing);
  });

  testWidgets('learned rules: monospaced pattern, arrow, category pill on a1', (
    tester,
  ) async {
    await _open(tester);
    final p = _palette(tester);
    expect(find.text('Aucune règle pour l’instant'), findsNothing);
    expect(find.text("Aucune règle pour l'instant"), findsOneWidget);

    await tester.tap(find.text('Lier + créer une règle'));
    await _settle(tester);

    final pill = find.text('Abonnements');
    expect(pill, findsOneWidget);
    expect(_fill(tester, pill), p.a1);
    expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);
    final row = find.ancestor(of: pill, matching: find.byType(Row)).first;
    final texts = find.descendant(of: row, matching: find.byType(Text));
    expect(
      texts.evaluate().any((e) => _isMono((e.widget as Text).style)),
      isTrue,
    );
    expect(find.text("Aucune règle pour l'instant"), findsNothing);
  });
}
