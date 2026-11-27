import '../model/transaction.dart';

/// Spending coefficient of each calendar month (index 0 = January).
///
/// For each year, a month's ratio is its spending over the mean monthly
/// spending of that year's months present in [history]; the coefficient is
/// the mean of those ratios over the years where the month exists. A month
/// without history gets 1.
List<double> seasonalCoefficients(List<Transaction> history) {
  final perMonth = <int, Map<int, int>>{};
  for (final t in history) {
    if (t.transferId != null || t.amount.cents >= 0) continue;
    final months = perMonth.putIfAbsent(t.date.year, () => {});
    months[t.date.month] = (months[t.date.month] ?? 0) - t.amount.cents;
  }
  final sums = List<double>.filled(12, 0);
  final counts = List<int>.filled(12, 0);
  for (final months in perMonth.values) {
    final mean = months.values.reduce((a, b) => a + b) / months.length;
    if (mean == 0) continue;
    for (final MapEntry(key: month, value: cents) in months.entries) {
      sums[month - 1] += cents / mean;
      counts[month - 1]++;
    }
  }
  return [
    for (var m = 0; m < 12; m++) counts[m] == 0 ? 1.0 : sums[m] / counts[m],
  ];
}
