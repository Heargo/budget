import 'package:budget/ui/widgets/app_toast.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

const _toast = Key('toast');
const _action = Key('toast.action');

BuildContext _context(WidgetTester tester) =>
    tester.element(find.byType(Scaffold).first);

Future<void> _show(
  WidgetTester tester,
  String message, {
  AppToastKind kind = AppToastKind.success,
  String? actionLabel,
  VoidCallback? onAction,
}) async {
  showAppToast(
    _context(tester),
    message,
    kind: kind,
    actionLabel: actionLabel,
    onAction: onAction,
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('shows the message in a toast', (tester) async {
    await pumpApp(tester);
    await _show(tester, 'Enregistré');

    expect(find.byKey(_toast), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(_toast),
        matching: find.text('Enregistré'),
      ),
      findsOneWidget,
    );
    expect(find.byKey(_action), findsNothing);
    expect(tester.getSize(find.byKey(_toast)).height, greaterThanOrEqualTo(56));
  });

  testWidgets('sits under the top inset + 16, in the upper half', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 40);
    tester.view.viewPadding = const FakeViewPadding(top: 40);
    addTearDown(tester.view.reset);
    await pumpApp(tester);
    await _show(tester, 'Enregistré');

    final top = tester.getTopLeft(find.byKey(_toast)).dy;
    expect(top, closeTo(56, 1));
    expect(
      tester.getBottomLeft(find.byKey(_toast)).dy,
      lessThan(tester.view.physicalSize.height / 2),
    );
  });

  testWidgets('disappears after 2.6 s', (tester) async {
    await pumpApp(tester);
    showAppToast(_context(tester), 'Enregistré');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2500));
    expect(find.byKey(_toast), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(find.byKey(_toast), findsNothing);
  });

  testWidgets('with an action it stays until 4.5 s', (tester) async {
    await pumpApp(tester);
    showAppToast(
      _context(tester),
      'Habitude supprimée',
      actionLabel: 'Annuler',
      onAction: () {},
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 4400));
    expect(find.byKey(_toast), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(find.byKey(_toast), findsNothing);
  });

  testWidgets('touching the action runs it and closes the toast', (
    tester,
  ) async {
    await pumpApp(tester);
    var calls = 0;
    await _show(
      tester,
      'Habitude supprimée',
      actionLabel: 'Annuler',
      onAction: () => calls++,
    );

    expect(
      find.descendant(of: find.byKey(_action), matching: find.text('Annuler')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(_action));
    await tester.pumpAndSettle();

    expect(calls, 1);
    expect(find.byKey(_toast), findsNothing);
  });

  testWidgets('a second toast replaces the first', (tester) async {
    await pumpApp(tester);
    await _show(tester, 'Premier');
    await _show(tester, 'Second');
    await tester.pumpAndSettle(const Duration(milliseconds: 100));

    expect(find.byKey(_toast), findsOneWidget);
    expect(find.text('Second'), findsOneWidget);
    expect(find.text('Premier'), findsNothing);
  });

  testWidgets('swiping up closes it', (tester) async {
    await pumpApp(tester);
    await _show(tester, 'Enregistré');

    await tester.drag(find.byKey(_toast), const Offset(0, -150));
    await tester.pumpAndSettle();

    expect(find.byKey(_toast), findsNothing);
  });

  testWidgets('is a live region and the action is at least 44 dp', (
    tester,
  ) async {
    await pumpApp(tester);
    await _show(
      tester,
      'Habitude supprimée',
      actionLabel: 'Annuler',
      onAction: () {},
    );

    bool isLive(Widget w) => w is Semantics && w.properties.liveRegion == true;
    final live =
        find
            .ancestor(
              of: find.byKey(_toast),
              matching: find.byWidgetPredicate(isLive),
            )
            .evaluate()
            .length +
        find
            .descendant(
              of: find.byKey(_toast),
              matching: find.byWidgetPredicate(isLive),
            )
            .evaluate()
            .length +
        (isLive(tester.widget(find.byKey(_toast))) ? 1 : 0);
    expect(live, greaterThanOrEqualTo(1));

    final size = tester.getSize(find.byKey(_action));
    expect(size.width, greaterThanOrEqualTo(44));
    expect(size.height, greaterThanOrEqualTo(44));
  });

  testWidgets('a warning shows "!", a success does not', (tester) async {
    await pumpApp(tester);
    await _show(tester, 'Saisissez un montant', kind: AppToastKind.warning);
    expect(
      find.descendant(of: find.byKey(_toast), matching: find.text('!')),
      findsOneWidget,
    );

    await _show(tester, 'Enregistré');
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(
      find.descendant(of: find.byKey(_toast), matching: find.text('!')),
      findsNothing,
    );
  });
}
