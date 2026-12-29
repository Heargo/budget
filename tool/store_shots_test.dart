import 'dart:io';
import 'dart:ui' as ui;

import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/history.dart';
import 'package:drift/native.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/helpers/pump_app.dart';

// `just store-shots`: the screenshots of the Play Store listing, from the demo
// data (never real data), with the fonts of an Android phone. A test only
// because the app runs without a device there.

const _size = Size(1080, 1920);
const _ratio = 2.625;

/// What to tap (a tooltip of the bottom bar, or a tab), and the file each screen is written to.
const _shots = {
  'fr-FR': [
    ('Accueil', '1-accueil'),
    ('Statistiques', '2-statistiques'),
    ('stats.tab.categories', '3-categories'),
    ('Comptes', '4-comptes'),
  ],
  'en-US': [
    ('Home', '1-home'),
    ('Statistics', '2-statistics'),
    ('stats.tab.categories', '3-categories'),
    ('Accounts', '4-accounts'),
  ],
};

Future<void> _loadFonts() async {
  final fonts =
      '${Platform.environment['FLUTTER_ROOT']}'
      '/bin/cache/artifacts/material_fonts';
  Future<ByteData> read(String file) async =>
      ByteData.sublistView(await File('$fonts/$file').readAsBytes());
  // Android falls back to Roboto: Poppins is not bundled yet.
  for (final family in ['Poppins', 'Roboto']) {
    final loader = FontLoader(family);
    for (final weight in ['Regular', 'Medium', 'Bold', 'Black']) {
      loader.addFont(read('Roboto-$weight.ttf'));
    }
    await loader.load();
  }
  // The arrow is not in Roboto: Android takes it from another font.
  final arrow = File('/usr/share/fonts/noto/NotoSansMath-Regular.ttf');
  if (!arrow.existsSync()) fail('missing font: ${arrow.path}');
  await (FontLoader(
    'sans-serif',
  )..addFont(arrow.readAsBytes().then(ByteData.sublistView))).load();
  await (FontLoader(
    'MaterialIcons',
  )..addFont(read('MaterialIcons-Regular.otf'))).load();
}

void main() {
  setUpAll(_loadFonts);

  for (final MapEntry(key: language, value: shots) in _shots.entries) {
    testWidgets('screenshots $language', (tester) async {
      tester.view
        ..physicalSize = _size
        ..devicePixelRatio = _ratio;
      addTearDown(tester.view.reset);
      debugDisableShadows = false;
      final db = await tester.runAsync(() async {
        final db = AppDatabase(NativeDatabase.memory());
        await seedDemoWithHistory(db);
        // The history has no income: balances of a real life, and no brand.
        await db.customStatement(
          'UPDATE accounts SET opening_balance = opening_balance + 3544378 '
          "WHERE id = 'acc-current'",
        );
        await db.customStatement(
          'UPDATE accounts SET opening_balance = opening_balance + 145000 '
          "WHERE id = 'acc-joint'",
        );
        await db.customStatement(
          "UPDATE transactions SET label = 'Supermarché' "
          "WHERE label = 'Carrefour City'",
        );
        return db;
      });
      await pumpApp(
        tester,
        database: db,
        locale: Locale(language.split('-')[0]),
      );

      for (final (tooltip, name) in shots) {
        await tester.tap(
          tooltip.startsWith('stats.')
              ? find.byKey(Key(tooltip))
              : find.byTooltip(tooltip).last,
        );
        await tester.pumpAndSettle();
        final layer =
            tester.binding.renderViews.first.debugLayer! as OffsetLayer;
        await tester.runAsync(() async {
          final image = await layer.toImage(Offset.zero & _size);
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File('store/$language/$name.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(png!.buffer.asUint8List());
        });
      }
      debugDisableShadows = true;
    });
  }
}
