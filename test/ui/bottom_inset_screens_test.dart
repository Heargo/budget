import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

const _systemInset = 48.0;

void _setSystemInset(WidgetTester tester, double bottom) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(400, 800);
  tester.view.padding = FakeViewPadding(bottom: bottom);
  tester.view.viewPadding = FakeViewPadding(bottom: bottom);
  addTearDown(tester.view.reset);
}

/// Scrolls the screen's outer scrollable to the bottom and checks that its
/// last visible text ends above the navigation bar.
Future<void> _expectLastItemAboveNavBar(WidgetTester tester) async {
  final scrollable = find.byType(Scrollable).first;
  final position = tester.state<ScrollableState>(scrollable).position;
  position.jumpTo(position.maxScrollExtent);
  await tester.pumpAndSettle();

  final navTop = tester.getTopLeft(find.byKey(const Key('shell.navBar'))).dy;
  final screenHeight = tester.view.physicalSize.height;
  var lastBottom = 0.0;
  for (final e
      in find
          .descendant(of: scrollable, matching: find.byType(Text))
          .evaluate()) {
    final r = tester.getRect(find.byWidget(e.widget).first);
    if (r.top < screenHeight && r.bottom > lastBottom) lastBottom = r.bottom;
  }
  expect(lastBottom, greaterThan(0));
  expect(lastBottom, lessThanOrEqualTo(navTop));
}

void main() {
  for (final (tooltip, title) in [
    ('Accueil', 'Dépenses du mois'),
    ('Statistiques', 'Statistiques'),
    ('Comptes', 'Mes comptes'),
    ('Synchro', null),
  ]) {
    testWidgets('$tooltip: last item is above the nav bar with a 48 dp inset', (
      tester,
    ) async {
      _setSystemInset(tester, _systemInset);
      await pumpApp(tester);
      if (tooltip != 'Accueil') {
        await tester.tap(find.byTooltip(tooltip).last);
        await tester.pumpAndSettle();
      }
      if (title != null) expect(find.text(title), findsWidgets);

      await _expectLastItemAboveNavBar(tester);
    });
  }
}
