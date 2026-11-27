import 'package:budget/ui/screens/add/amount_input_logic.dart';
import 'package:flutter_test/flutter_test.dart';

String _type(List<AmountKey> keys) =>
    keys.fold('', (current, key) => applyKey(current, key));

void main() {
  const comma = AmountKey.comma;
  const delete = AmountKey.delete;
  AmountKey d(int n) => AmountKey.digit(n);

  test('1 2 , 5 0 7 gives 12,50 (seventh key ignored: 2 decimals max)', () {
    expect(_type([d(1), d(2), comma, d(5), d(0), d(7)]), '12,50');
  });

  test('a lone comma gives "0,"', () {
    expect(_type([comma]), '0,');
  });

  test('a second comma is ignored', () {
    expect(_type([d(1), comma, comma, d(5)]), '1,5');
  });

  test('delete removes the last character', () {
    expect(_type([d(1), d(2), comma, d(5), delete]), '12,');
    expect(_type([d(1), d(2), comma, d(5), delete, delete]), '12');
  });

  test('delete on an empty amount stays empty', () {
    expect(applyKey('', delete), '');
  });

  test('digits stop at 8 characters', () {
    final eight = _type([for (var i = 1; i <= 8; i++) d(i)]);
    expect(eight, '12345678');
    expect(applyKey(eight, d(9)), '12345678');
    expect(applyKey(eight, comma), '12345678');
  });

  test('amountToCents converts to integer cents', () {
    expect(amountToCents('12,50'), 1250);
    expect(amountToCents('12,5'), 1250);
    expect(amountToCents('12'), 1200);
    expect(amountToCents('300'), 30000);
    expect(amountToCents('0,05'), 5);
  });

  test('amountToCents of an empty amount is null', () {
    expect(amountToCents(''), isNull);
  });
}
