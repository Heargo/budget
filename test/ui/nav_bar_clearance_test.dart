import 'package:budget/ui/shell.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Future<double> _clearance(WidgetTester tester, double inset) async {
  late double value;
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(viewPadding: EdgeInsets.only(bottom: inset)),
      child: Builder(
        builder: (context) {
          value = navBarClearance(context);
          return const SizedBox();
        },
      ),
    ),
  );
  return value;
}

void main() {
  testWidgets('navBarClearance is 68 + 16 + 24 without system inset', (
    tester,
  ) async {
    expect(await _clearance(tester, 0), 108);
  });

  testWidgets('navBarClearance adds the system bottom inset', (tester) async {
    expect(await _clearance(tester, 48), 156);
  });
}
