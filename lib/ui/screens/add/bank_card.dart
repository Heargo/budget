import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/entry.dart';
import '../../../domain/model/transaction.dart';
import '../../../domain/model/transaction_source.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/category_icons.dart';

/// The "Linked to the bank" card of an edited entry carrying a `bankReference`,
/// with the linked bank transaction when the history still has it.
class BankCard extends ConsumerWidget {
  const BankCard({
    super.key,
    required this.entry,
    required this.unlocked,
    required this.onUnlock,
  });

  final Transaction entry;
  final bool unlocked;
  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final reference = entry.bankReference;
    final bank = reference == null
        ? null
        : ref
              .watch(
                linkedBankTransactionProvider((
                  accountId: entry.accountId,
                  reference: reference,
                )),
              )
              .value;
    final delay = bank == null
        ? 0
        : DateTime.utc(
                bank.bookingDate.year,
                bank.bookingDate.month,
                bank.bookingDate.day,
              )
              .difference(
                DateTime.utc(entry.date.year, entry.date.month, entry.date.day),
              )
              .inDays;
    final booked = [
      if (bank != null)
        '${l10n.bankCardBooked(DateFormat.MMMd(locale).format(bank.bookingDate))}'
            '${delay == 0 ? '' : ' ${l10n.bankCardDelay(delay > 0 ? '+$delay' : '−${-delay}')}'}',
      if (reference != null) l10n.bankCardRef(reference),
    ].join(' · ');
    final mono = TextStyle(
      fontFamily: 'monospace',
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: p.ink,
    );
    return Container(
      key: const Key('edit.bankBanner'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.a2,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: p.ink, shape: BoxShape.circle),
                child: const Icon(
                  bankLinkedIcon,
                  size: 24,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.bankLinkedTitle,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: p.ink,
                      ),
                    ),
                    Text(
                      entry.source == TransactionSource.bank
                          ? l10n.bankCardSubtitleBank
                          : l10n.bankCardSubtitleMatched,
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (booked.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              l10n.bankCardBlock.toUpperCase(),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: p.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            if (bank != null)
              Row(
                children: [
                  Expanded(child: Text(bank.rawLabel, style: mono)),
                  Text(bank.amount.format(locale, signed: true), style: mono),
                ],
              ),
            Text(
              booked,
              style: TextStyle(fontSize: 12, color: p.textSecondary),
            ),
          ],
          if (!unlocked) ...[
            const SizedBox(height: 10),
            Text(
              l10n.bankCardNote,
              style: TextStyle(fontSize: 12, color: p.textSecondary),
            ),
            TextButton(
              key: const Key('edit.unlock'),
              onPressed: onUnlock,
              child: Text(
                l10n.editAnywayButton,
                style: TextStyle(color: p.ink),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
