import 'package:material_ui/material_ui.dart';

import '../../application/bank_links.dart';
import '../../domain/model/transaction_source.dart';
import '../../l10n/app_localizations.dart';
import '../theme/palettes.dart';
import 'category_icons.dart';

const _statusGrey = Color(0xFF8A8A92);
const _statusRed = Color(0xFFB42318);

/// What sits under the amount of an operation: its bank status icon, or the
/// small pill telling where it comes from when it has no status.
class SourceBadge extends StatelessWidget {
  const SourceBadge({super.key, required this.source, this.status});

  final TransactionSource source;
  final BankStatusInfo? status;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final info = status;
    if (info != null) {
      final (icon, color, label) = switch (info.status) {
        BankStatus.linked => (
          bankLinkedIcon,
          _statusGrey,
          info.bankLabel == null
              ? l10n.bankLinkedTitle
              : '${l10n.bankLinkedTitle} · ${info.bankLabel}',
        ),
        BankStatus.pending => (
          bankPendingIcon,
          _statusGrey,
          l10n.bankStatusPending,
        ),
        BankStatus.absent => (
          bankAbsentIcon,
          _statusRed,
          l10n.bankStatusAbsent,
        ),
      };
      return Semantics(
        label: label,
        excludeSemantics: true,
        child: Icon(icon, size: 14, color: color),
      );
    }
    // A bank or matched entry without status (unlinked account) has no pill.
    if (source == TransactionSource.bank ||
        source == TransactionSource.matched) {
      return const SizedBox.shrink();
    }
    final (label, color) = switch (source) {
      TransactionSource.manual => (l10n.sourceManual, p.bg),
      TransactionSource.imported => (l10n.sourceImported, p.a3),
      _ => (l10n.sourceAdjustment, p.soft),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(label, style: TextStyle(fontSize: 11, color: p.ink)),
    );
  }
}
