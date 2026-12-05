import 'package:budget/application/forecast.dart';
import 'package:budget/domain/forecast/account_filter.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The month forecast total of all accounts, read from the running app's
/// provider (the home screen no longer shows it).
///
/// The provider runs in the test's fake-async zone: pump frames, with a
/// little real time for the database, until it has a fresh value.
Future<Money> forecastTotal(WidgetTester tester) async {
  final container = ProviderScope.containerOf(
    tester.element(find.byType(BudgetApp)),
  );
  final provider = monthForecastProvider(const AccountFilter.all());
  final sub = container.listen(provider, (_, _) {});
  addTearDown(sub.close);
  for (var i = 0; i < 100; i++) {
    final value = container.read(provider);
    if (value.hasValue && !value.isLoading) return value.requireValue.total;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
  }
  fail('monthForecastProvider never produced a value');
}
