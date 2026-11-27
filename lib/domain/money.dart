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

  @override
  bool operator ==(Object other) => other is Money && other.cents == cents;

  @override
  int get hashCode => cents.hashCode;

  @override
  String toString() => 'Money($cents)';
}
