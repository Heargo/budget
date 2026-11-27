import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/dashboard/month_summary.dart';
import '../../../domain/model/category.dart';
import '../../../domain/model/transaction.dart';
import '../../../domain/model/transaction_source.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/category_icons.dart';
import '../../widgets/icon_circle.dart';
import '../../widgets/pastel_card.dart';
import '../add/add_screen.dart';

/// Pastel cards, two per row, for the most spent categories.
class CategoryGrid extends StatelessWidget {
  const CategoryGrid({super.key, required this.items});

  final List<CategorySpend> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < items.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _CategoryCard(item: items[i])),
                const SizedBox(width: 12),
                Expanded(
                  child: i + 1 < items.length
                      ? _CategoryCard(item: items[i + 1])
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.item});

  final CategorySpend item;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final percent = item.budgetPercent;
    return PastelCard(
      color: p.resolve(item.category.colorRef),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconCircle(
                icon: categoryIcon(item.category.iconId),
                color: p.card,
                size: 36,
              ),
              const Spacer(),
              if (percent != null)
                Flexible(
                  child: Text(
                    l10n.percentOfBudget(percent),
                    style: TextStyle(fontSize: 11, color: p.textSecondary),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            item.category.name,
            style: TextStyle(fontSize: 13, color: p.textSecondary),
          ),
          const SizedBox(height: 2),
          Text(
            item.spent.format(locale),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: ((percent ?? 0) / 100).clamp(0, 1),
              minHeight: 6,
              color: p.ink,
              backgroundColor: p.card,
            ),
          ),
        ],
      ),
    );
  }
}

/// White cards for the scheduled expenses still due this month.
class UpcomingList extends StatelessWidget {
  const UpcomingList({
    super.key,
    required this.items,
    required this.accountNames,
  });

  final List<UpcomingPayment> items;
  final Map<String, String> accountNames;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final dateFormat = DateFormat.MMMd(locale);
    return Column(
      children: [
        for (final u in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _WhiteCard(
              child: Row(
                children: [
                  IconCircle(icon: Icons.event_rounded, color: p.a3),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          u.label,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          [
                            l10n.directDebit,
                            dateFormat.format(u.date),
                            accountNames[u.accountId] ?? '',
                          ].join(' · '),
                          style: TextStyle(
                            fontSize: 12,
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    u.amount.format(locale),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// The latest operations in one white card.
class RecentOperations extends StatelessWidget {
  const RecentOperations({
    super.key,
    required this.items,
    required this.categories,
    required this.accountNames,
  });

  final List<Transaction> items;
  final List<Category> categories;
  final Map<String, String> accountNames;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final dateFormat = DateFormat.MMMd(locale);
    final byId = {for (final c in categories) c.id: c};
    return _WhiteCard(
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(height: 14),
            Builder(
              builder: (context) {
                final t = items[i];
                final category = byId[t.categoryId];
                final (badge, badgeColor) = switch (t.source) {
                  TransactionSource.manual => (
                    l10n.sourceManual,
                    const Color(0xFFEDEDF0),
                  ),
                  TransactionSource.bank => (l10n.sourceBank, p.a2),
                  TransactionSource.matched => (l10n.sourceMatched, p.a1),
                  TransactionSource.imported => (l10n.sourceImported, p.a3),
                };
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => AddScreen(editing: t),
                    ),
                  ),
                  child: Row(
                    children: [
                      IconCircle(
                        icon: category == null
                            ? Icons.swap_horiz_rounded
                            : categoryIcon(category.iconId),
                        color: category == null
                            ? p.a3
                            : p.resolve(category.colorRef),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.label,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${dateFormat.format(t.date)} · '
                              '${accountNames[t.accountId] ?? ''}',
                              style: TextStyle(
                                fontSize: 12,
                                color: p.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            t.amount.format(locale, signed: true),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: t.amount.cents > 0 ? p.positive : p.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: badgeColor,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              badge,
                              style: TextStyle(fontSize: 11, color: p.ink),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _WhiteCard extends StatelessWidget {
  const _WhiteCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return DefaultTextStyle.merge(
      style: TextStyle(color: p.ink),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(22),
        ),
        child: child,
      ),
    );
  }
}
