import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/pump_app.dart';

void main() {
  testWidgets('shows the monthly spending title in French', (tester) async {
    await pumpApp(tester);
    expect(find.text('Dépenses du mois'), findsOneWidget);
  });

  testWidgets('shows the monthly spending title in English', (tester) async {
    await pumpApp(tester, locale: const Locale('en'));
    expect(find.text('Monthly spending'), findsOneWidget);
  });
}
