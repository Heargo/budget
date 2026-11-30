import 'package:budget/application/backup.dart';
import 'package:budget/application/categories.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/data/repositories/drift_category_repository.dart';
import 'package:budget/domain/backup/backup_codec.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/model/color_ref.dart';
import 'package:budget/ui/theme/palettes.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/backup_fixtures.dart';
import '../../helpers/pump_app.dart';

void _phoneView(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Finder _inSheet(Finder f) =>
    find.descendant(of: find.byType(BottomSheet), matching: f);

/// Every colour pill of the open sheet: 16 palette colours + the custom one.
List<Finder> _pills() => [
  for (var i = 1; i <= 16; i++) _inSheet(find.byTooltip('Couleur $i')),
  _inSheet(find.byTooltip('Couleur personnalisée')),
];

Future<void> _expectSixteenPlusCustom(WidgetTester tester) async {
  final first = _pills().first;
  await tester.ensureVisible(first);
  await tester.pumpAndSettle();
  final rows = <double>{};
  for (final (i, pill) in _pills().indexed) {
    expect(pill, findsOneWidget, reason: 'pill $i');
    final rect = tester.getRect(pill);
    expect(rect.left, greaterThanOrEqualTo(0), reason: 'pill $i');
    expect(rect.right, lessThanOrEqualTo(390), reason: 'pill $i');
    expect(rect.height, greaterThanOrEqualTo(44), reason: 'pill $i');
    rows.add(rect.top);
  }
  expect(rows, hasLength(2), reason: 'two wrapped rows');
  // No horizontal scrolling around the pills.
  expect(
    find.ancestor(
      of: first,
      matching: find.byWidgetPredicate(
        (w) =>
            w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
      ),
    ),
    findsNothing,
  );
}

void main() {
  testWidgets('new category sheet: 16 colours and the custom one on two '
      'rows at 390 dp', (tester) async {
    _phoneView(tester);
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Ajouter une opération'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+ Nouvelle'));
    await tester.pumpAndSettle();

    await _expectSixteenPlusCustom(tester);
  });

  testWidgets('new category sheet: the 12th colour is saved as '
      'ColorRef.palette(11)', (tester) async {
    _phoneView(tester);
    final db = await pumpApp(tester);
    final before = (await tester.runAsync(
      () => db.select(db.categories).get(),
    ))!.map((c) => c.id).toSet();
    await tester.tap(find.byTooltip('Ajouter une opération'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+ Nouvelle'));
    await tester.pumpAndSettle();
    await tester.enterText(
      _inSheet(find.widgetWithText(TextField, 'Nom')),
      'Loisirs bis',
    );
    await tester.pump();

    final pill = _inSheet(find.byTooltip('Couleur 12'));
    await tester.ensureVisible(pill);
    await tester.pumpAndSettle();
    await tester.tap(pill);
    await tester.pumpAndSettle();
    await tester.tap(_inSheet(find.text('Créer la catégorie')));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();

    final added = (await tester.runAsync(() => db.select(db.categories).get()))!
        .where((c) => !before.contains(c.id))
        .toList();
    expect(added, hasLength(1));
    expect(added.single.colorIndex, 11);
    expect(added.single.colorArgb, isNull);
  });

  testWidgets('account sheet: the same 16 colours and the custom one at '
      '390 dp', (tester) async {
    _phoneView(tester);
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Comptes'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Ajouter un compte'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajouter un compte'));
    await tester.pumpAndSettle();

    await _expectSixteenPlusCustom(tester);
  });

  test('a backup with palette index 15 restores it unchanged', () async {
    final db = await demoDatabase();
    addTearDown(db.close);
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(
          FixedClock(DateTime.utc(2026, 11, 27, 10)),
        ),
      ],
    );
    addTearDown(container.dispose);
    final json = editedBackupJson((json) {
      final cats = json['categories'] as List<dynamic>;
      (cats.first as Map<String, dynamic>)['color'] = {'palette': 15};
    });

    await restoreBackup(
      container.read(useCaseRefProvider),
      BackupCodec.decode(json),
    );

    final restored = await DriftCategoryRepository(db).watchAll().first;
    expect(
      restored.where((c) => c.colorRef == const ColorRef.palette(15)),
      hasLength(1),
    );
    final ref = restored.firstWhere((c) => c.colorRef.paletteIndex == 15);
    expect(Palettes.pastel.resolve(ref.colorRef), const Color(0xFFDDDBE6));
  });
}
