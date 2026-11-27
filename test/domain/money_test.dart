import 'package:budget/domain/money.dart';
import 'package:flutter_test/flutter_test.dart';

// fr grouping separator is U+202F (narrow no-break space), the space before
// the euro sign is U+00A0, the minus is U+2212 (see ## Red in the ticket).
void main() {
  group('Money format', () {
    test('formats a positive amount in French', () {
      expect(const Money(184230).format('fr'), '1 842,30 €');
    });

    test('formats a negative amount in French with the typographic minus', () {
      expect(const Money(-5420).format('fr'), '−54,20 €');
    });

    test('formats a positive amount in English', () {
      expect(const Money(184230).format('en'), '€1,842.30');
    });

    test('prefixes a plus sign on request', () {
      expect(const Money(1850).format('fr', signed: true), '+18,50 €');
    });

    test('formats zero', () {
      expect(const Money(0).format('fr'), '0,00 €');
    });
  });

  group('Money arithmetic', () {
    test('keeps cents as an int', () {
      expect(const Money(1999).cents, 1999);
    });

    test('adds and subtracts', () {
      expect(const Money(1000) + const Money(250), const Money(1250));
      expect(const Money(1000) - const Money(1250), const Money(-250));
    });

    test('negates and takes the absolute value', () {
      expect(-const Money(420), const Money(-420));
      expect(const Money(-420).abs(), const Money(420));
    });

    test('has value equality', () {
      expect(const Money(5) == const Money(5), isTrue);
      expect(const Money(5).hashCode, const Money(5).hashCode);
      expect(const Money(5) == const Money(6), isFalse);
    });

    test('adds without floating point drift', () {
      expect(const Money(10) + const Money(20), const Money(30));
    });

    test('dropZeroCents drops only zero cents', () {
      expect(
        const Money(245000).format('fr', dropZeroCents: true),
        '2\u202f450\u00a0€',
      );
      expect(
        const Money(245050).format('fr', dropZeroCents: true),
        '2\u202f450,50\u00a0€',
      );
      expect(const Money(245000).format('en', dropZeroCents: true), '€2,450');
      expect(
        const Money(245050).format('en', dropZeroCents: true),
        '€2,450.50',
      );
    });
  });
}
