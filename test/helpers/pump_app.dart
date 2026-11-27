import 'package:budget/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Mounts the whole app for a widget test.
///
/// [overrides] replace providers (in-memory database, fixed clock…);
/// [locale] defaults to French, the template locale.
Future<void> pumpApp(
  WidgetTester tester, {
  List<Override> overrides = const [],
  Locale locale = const Locale('fr'),
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: BudgetApp(locale: locale),
    ),
  );
  await tester.pumpAndSettle();
}
