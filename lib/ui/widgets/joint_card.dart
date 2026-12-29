import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/entry.dart';
import '../../application/providers.dart';
import '../../application/sharing.dart';
import '../../domain/model/account.dart';
import '../../l10n/app_localizations.dart';
import '../theme/palettes.dart';
import 'joint_labels.dart';

/// Entry to the shared joint account, in the Sync tab; absent without a joint
/// account.
class JointCard extends ConsumerWidget {
  const JointCard({super.key, this.onTap});

  /// Opens the shared account screen (navigation is the shell's job).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final share = ref.watch(sharingStateProvider).value;
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final account =
        accounts.where((a) => a.id == share?.accountId).firstOrNull ??
        accounts.where((a) => a.kind == AccountKind.joint).firstOrNull;
    if (share == null || account == null) return const SizedBox.shrink();
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final shared = share.accountId != null;
    final toChoose = share.disagreements.length;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Material(
        key: const Key('sync.joint'),
        color: p.card,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 68),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: p.a2,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.group_rounded, size: 20, color: p.ink),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.jointAccountTitle,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          shared
                              ? sharedEntryText(
                                  l10n,
                                  Localizations.localeOf(context).languageCode,
                                  otherPersonName(l10n, account),
                                  share,
                                  ref.watch(clockProvider).now(),
                                )
                              : l10n.jointShareEntry,
                          style: TextStyle(
                            fontSize: 11,
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (toChoose > 0) ...[
                    Container(
                      constraints: const BoxConstraints(
                        minWidth: 24,
                        minHeight: 24,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: p.a3,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '$toChoose',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: p.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Icon(Icons.chevron_right_rounded, size: 18, color: p.ink),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
