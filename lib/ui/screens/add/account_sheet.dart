import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/entry.dart';
import '../../../domain/model/account.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/bottom_sheet_scaffold.dart';
import '../../widgets/icon_circle.dart';
import '../../widgets/pastel_card.dart';

/// Opens the account sheet; resolves to the chosen account id, if any.
Future<String?> showAccountSheet(
  BuildContext context, {
  required List<Account> accounts,
  required String? selectedId,
}) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (_) => _AccountSheet(accounts: accounts, selectedId: selectedId),
);

class _AccountSheet extends StatelessWidget {
  const _AccountSheet({required this.accounts, required this.selectedId});

  final List<Account> accounts;
  final String? selectedId;

  @override
  Widget build(BuildContext context) {
    return BottomSheetScaffold(
      title: AppLocalizations.of(context).chooseAccountTitle,
      child: ListView.separated(
        shrinkWrap: true,
        itemCount: accounts.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, i) => _AccountCard(
          account: accounts[i],
          selected: accounts[i].id == selectedId,
        ),
      ),
    );
  }
}

class _AccountCard extends ConsumerWidget {
  const _AccountCard({required this.account, required this.selected});

  final Account account;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final balance = ref.watch(accountBalanceProvider(account.id)).value;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.of(context).pop(account.id),
        child: PastelCard(
          color: p.resolve(account.colorRef),
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              IconCircle(
                icon: Icons.account_balance_rounded,
                color: p.card,
                size: 44,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      l10n.accountNumberMask(account.number),
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                  ],
                ),
              ),
              if (balance != null)
                Text(
                  balance.format(locale),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              const SizedBox(width: 10),
              Icon(
                selected ? Icons.check_circle_rounded : null,
                color: p.ink,
                size: 24,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
