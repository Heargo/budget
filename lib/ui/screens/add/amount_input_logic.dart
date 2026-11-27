/// A key of the amount keypad.
sealed class AmountKey {
  const AmountKey();

  const factory AmountKey.digit(int value) = DigitKey;
  static const comma = CommaKey();
  static const delete = DeleteKey();
}

final class DigitKey extends AmountKey {
  const DigitKey(this.value) : assert(value >= 0 && value <= 9);

  final int value;
}

final class CommaKey extends AmountKey {
  const CommaKey();
}

final class DeleteKey extends AmountKey {
  const DeleteKey();
}

const _maxLength = 8;
const _maxDecimals = 2;

/// The amount text after pressing [key]: 8 characters and 2 decimals at most,
/// a single comma, and a lone comma gives `0,`.
String applyKey(String current, AmountKey key) {
  switch (key) {
    case DeleteKey():
      return current.isEmpty
          ? current
          : current.substring(0, current.length - 1);
    case CommaKey():
      if (current.contains(',')) return current;
      if (current.isEmpty) return '0,';
      return current.length >= _maxLength ? current : '$current,';
    case DigitKey(:final value):
      if (current.length >= _maxLength) return current;
      final comma = current.indexOf(',');
      if (comma >= 0 && current.length - comma - 1 >= _maxDecimals) {
        return current;
      }
      if (current == '0') return '$value';
      return '$current$value';
  }
}

/// Integer cents of an amount text such as `12,5`; null when empty.
int? amountToCents(String amount) {
  if (amount.isEmpty) return null;
  final parts = amount.split(',');
  final whole = int.tryParse(parts[0].isEmpty ? '0' : parts[0]);
  if (whole == null) return null;
  var frac = parts.length > 1 ? parts[1] : '';
  frac = frac.padRight(2, '0');
  final cents = int.tryParse(frac.isEmpty ? '0' : frac.substring(0, 2));
  if (cents == null) return null;
  return whole * 100 + cents;
}
