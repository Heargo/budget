import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/bank_links.dart';
import '../../../application/dashboard/month_summary.dart';
import '../../../domain/model/category.dart';
import '../../../domain/model/transaction.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/category_icons.dart';
import '../../widgets/done_by.dart';
import '../../widgets/icon_circle.dart';
import '../../widgets/section_header.dart';
import '../../widgets/shown_label.dart';
import '../../widgets/source_badge.dart';
import '../add/add_screen.dart';

const _barTrack = Color(0xFFEFEFF2);

/// The Par catégorie card of the carousel: the most spent categories in
/// compact rows.
class CategoriesCard extends StatelessWidget {
  const CategoriesCard({
    super.key,
    required this.items,
    required this.onSeeAll,
  });

  final List<CategorySpend> items;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(28),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: p.ink),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeader(
              title: l10n.byCategoryTitle,
              actionLabel: l10n.seeAll,
              onAction: onSeeAll,
            ),
            for (final item in items)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    children: [
                      IconCircle(
                        icon: categoryIcon(item.category.iconId),
                        color: p.resolve(item.category.colorRef),
                        size: 32,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item.category.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  item.spent.format(locale),
                                  maxLines: 1,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(2),
                              child: LinearProgressIndicator(
                                value: ((item.budgetPercent ?? 0) / 100).clamp(
                                  0,
                                  1,
                                ),
                                minHeight: 4,
                                color: p.ink,
                                backgroundColor: _barTrack,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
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
                          shownLabel(l10n, u.label),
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
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => AddScreen(editing: t),
                    ),
                  ),
                  child: Row(
                    children: [
                      DoneByBadge(
                        personId: t.personId,
                        child: IconCircle(
                          icon: category == null
                              ? Icons.swap_horiz_rounded
                              : categoryIcon(category.iconId),
                          color: category == null
                              ? p.a3
                              : p.resolve(category.colorRef),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              shownLabel(AppLocalizations.of(context), t.label),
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
                          Consumer(
                            builder: (context, ref, _) => SourceBadge(
                              source: t.source,
                              status: ref.watch(bankStatusLookupProvider)(t),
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
