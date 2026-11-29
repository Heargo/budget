import 'package:budget/ui/theme/palettes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

const _ink = Color(0xFF141416);

Future<void> _openSettings(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('home.settings')));
  await tester.pumpAndSettle();
}

/// The 24 dp swatches of a card, in order.
List<Color> _swatches(WidgetTester tester, String id) {
  final boxes = find.descendant(
    of: find.byKey(Key('settings.palette.$id')),
    matching: find.byType(DecoratedBox),
  );
  final colors = <Color>[];
  for (final element in boxes.evaluate()) {
    final decoration = (element.widget as DecoratedBox).decoration;
    if (decoration is! BoxDecoration || decoration.color == null) continue;
    final size = tester.getSize(find.byElementPredicate((e) => e == element));
    if (size == const Size(24, 24)) colors.add(decoration.color!);
  }
  return colors;
}

/// Whether the card (or a box around it) has the 2 px ink selection border.
bool _hasInkBorder(WidgetTester tester, String id) {
  final card = find.byKey(Key('settings.palette.$id'));
  final boxes = [
    ...find
        .descendant(of: card, matching: find.byType(DecoratedBox))
        .evaluate(),
    ...find.ancestor(of: card, matching: find.byType(DecoratedBox)).evaluate(),
  ];
  return boxes.any((e) {
    final d = (e.widget as DecoratedBox).decoration;
    if (d is! BoxDecoration) return false;
    final border = d.border;
    return border is Border &&
        border.top.color == _ink &&
        border.top.width == 2 &&
        d.shape == BoxShape.rectangle;
  });
}

void main() {
  testWidgets('each palette card shows a1, a2, a3 and accent, then its name', (
    tester,
  ) async {
    await pumpApp(tester);
    await _openSettings(tester);

    for (final entry in {
      'pastel': (Palettes.pastel, 'Pastel'),
      'ocean': (Palettes.ocean, 'Océan'),
      'sunset': (Palettes.sunset, 'Sunset'),
      'sage': (Palettes.sage, 'Sauge'),
    }.entries) {
      final (p, name) = entry.value;
      expect(_swatches(tester, entry.key), [p.a1, p.a2, p.a3, p.accent]);
      expect(
        find.descendant(
          of: find.byKey(Key('settings.palette.${entry.key}')),
          matching: find.text(name),
        ),
        findsOneWidget,
      );
    }
  });

  testWidgets('the active palette alone has the 2 px ink border', (
    tester,
  ) async {
    await pumpApp(tester);
    await _openSettings(tester);

    expect(_hasInkBorder(tester, 'pastel'), isTrue);
    expect(_hasInkBorder(tester, 'ocean'), isFalse);

    await tester.tap(find.byKey(const Key('settings.palette.ocean')));
    await tester.pumpAndSettle();

    expect(_hasInkBorder(tester, 'ocean'), isTrue);
    expect(_hasInkBorder(tester, 'pastel'), isFalse);
  });

  testWidgets('palette cards keep Semantics(selected:)', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester);
    await _openSettings(tester);

    expect(
      tester.getSemantics(find.bySemanticsLabel('Pastel')),
      matchesSemantics(
        label: 'Pastel',
        isButton: true,
        isSelected: true,
        hasSelectedState: true,
        hasTapAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('a palette card is at least 48 dp tall', (tester) async {
    await pumpApp(tester);
    await _openSettings(tester);

    final size = tester.getSize(find.byKey(const Key('settings.palette.sage')));
    expect(size.height, greaterThanOrEqualTo(48));
  });
}
