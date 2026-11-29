/// An amount of euros in cents. Expenses are negative, income positive.
class Money {
  const Money(this.cents);

  final int cents;

  Money operator +(Money other) => Money(cents + other.cents);
  Money operator -(Money other) => Money(cents - other.cents);
  Money operator -() => Money(-cents);

  Money abs() => Money(cents.abs());

  /// Formats for [locale] (`'fr'` or `'en'`): `1 842,30 €` / `€1,842.30`.
  /// With [signed], positive amounts get a leading `+`; with [dropZeroCents], the
  /// cents are dropped when they are zero (`2 450 €`).
  String format(
    String locale, {
    bool signed = false,
    bool dropZeroCents = false,
  }) {
    final fr = locale == 'fr';
    final abs = cents.abs();
    final whole = (abs ~/ 100).toString();
    final frac = (abs % 100).toString().padLeft(2, '0');
    final groupSep = fr ? ' ' : ',';
    final buf = StringBuffer();
    for (var i = 0; i < whole.length; i++) {
      if (i > 0 && (whole.length - i) % 3 == 0) buf.write(groupSep);
      buf.write(whole[i]);
    }
    final number = dropZeroCents && abs % 100 == 0
        ? '$buf'
        : '$buf${fr ? ',' : '.'}$frac';
    final sign = cents < 0 ? '−' : (signed && cents > 0 ? '+' : '');
    return fr ? '$sign$number €' : '$sign€$number';
  }

  /// Formats rounded to the euro, half up on the absolute value, no cents:
  /// `1 240 €` / `€1,240`.
  String formatRounded(String locale) {
    final euros = (cents.abs() + 50) ~/ 100;
    return Money(cents < 0 ? -euros * 100 : euros * 100)
        .format(locale, dropZeroCents: true);
  }

  @override
  bool operator ==(Object other) => other is Money && other.cents == cents;

  @override
  int get hashCode => cents.hashCode;

  @override
  String toString() => 'Money($cents)';
}

final _euroPattern = RegExp(r'^(-)?(\d+)(?:[.,](\d{1,2}))?$');

/// Cents of a free-typed euro amount ("12", "12,5", "12.50"); null when
/// invalid. A leading `-` is only accepted with [allowNegative]. Integer
/// arithmetic only, so no precision is lost.
int? parseEuroCents(String input, {bool allowNegative = false}) {
  final match = _euroPattern.firstMatch(input.trim());
  if (match == null) return null;
  final negative = match.group(1) != null;
  if (negative && !allowNegative) return null;
  final euros = int.tryParse(match.group(2)!);
  if (euros == null) return null;
  final cents =
      euros * 100 + int.parse((match.group(3) ?? '0').padRight(2, '0'));
  return negative ? -cents : cents;
}

/// Formats [cents] for an input field: `12,50`, `-12,50`; no grouping.
/// Round-trips with [parseEuroCents] (`allowNegative: true`).
String formatEuroInput(int cents) {
  final abs = cents.abs();
  final frac = (abs % 100).toString().padLeft(2, '0');
  return '${cents < 0 ? '-' : ''}${abs ~/ 100},$frac';
}
