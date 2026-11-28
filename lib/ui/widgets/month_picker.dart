import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/dashboard/shown_month.dart';
import '../theme/palettes.dart';

/// Asks for one of the months that have operations; null when dismissed.
Future<DateTime?> pickMonth(
  BuildContext context,
  WidgetRef ref,
  DateTime shown,
) async {
  final months = await ref.read(selectableMonthsProvider.future);
  if (!context.mounted) return null;
  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    builder: (_) => MonthPickerSheet(months: months, shown: shown),
  );
}

String formatMonthLabel(String locale, DateTime month) =>
    toBeginningOfSentenceCase(DateFormat.yMMMM(locale).format(month), locale);

class MonthPickerSheet extends StatelessWidget {
  const MonthPickerSheet({
    super.key,
    required this.months,
    required this.shown,
  });

  final List<DateTime> months;
  final DateTime shown;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final locale = Localizations.localeOf(context).languageCode;
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          for (final m in months)
            ListTile(
              key: Key('home.monthPicker.${DateFormat('yyyy-MM').format(m)}'),
              minTileHeight: 48,
              title: Text(formatMonthLabel(locale, m)),
              selected: m == shown,
              selectedColor: p.ink,
              trailing: m == shown ? const Icon(Icons.check_rounded) : null,
              onTap: () => Navigator.of(context).pop(m),
            ),
        ],
      ),
    );
  }
}

class MonthButton extends StatelessWidget {
  const MonthButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        key: const Key('home.month'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.calendar_month_rounded, size: 20, color: p.ink),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: p.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
