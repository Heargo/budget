import 'package:budget/domain/model/person.dart';
import 'package:budget/l10n/app_localizations.dart';
import 'package:budget/ui/theme/budget_theme.dart';
import 'package:budget/ui/theme/palettes.dart';
import 'package:budget/ui/widgets/done_by.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final scale in [1.0, 1.5]) {
    testWidgets('Fait par fits a 320 dp screen at text scale $scale', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: BudgetTheme.of(Palettes.pastel),
          locale: const Locale('fr'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: DoneByPicker(
                persons: (
                  people: const [
                    Person(id: 'me', name: 'Hugo'),
                    Person(id: 'other', name: 'Léa'),
                  ],
                  me: 'me',
                ),
                selected: null,
                onSelect: (_) {},
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      for (final text in ['Fait par', 'à préciser', 'Hugo', 'Léa']) {
        final paragraph = tester.renderObject<RenderParagraph>(find.text(text));
        expect(paragraph.didExceedMaxLines, isFalse, reason: text);
        // One line: not squeezed into a column of letters.
        expect(
          paragraph.size.height,
          lessThan(paragraph.text.style!.fontSize! * scale * 2),
          reason: text,
        );
        final rect = tester.getRect(find.text(text));
        expect(rect.left, greaterThanOrEqualTo(20), reason: text);
        expect(rect.right, lessThanOrEqualTo(300), reason: text);
      }
    });
  }
}
