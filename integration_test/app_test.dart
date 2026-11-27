import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/helpers/pump_app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the app starts on the monthly spending screen', (tester) async {
    await pumpApp(tester);
    expect(find.text('Dépenses du mois'), findsOneWidget);
  });
}
