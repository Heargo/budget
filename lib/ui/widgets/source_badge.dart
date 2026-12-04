import 'package:material_ui/material_ui.dart';

import '../../domain/model/transaction_source.dart';
import '../../l10n/app_localizations.dart';
import '../theme/palettes.dart';

/// The small pill telling where an operation comes from.
class SourceBadge extends StatelessWidget {
  const SourceBadge({super.key, required this.source});

  final TransactionSource source;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    if (source == TransactionSource.bank ||
        source == TransactionSource.matched) {
      return Semantics(
        label: source == TransactionSource.bank
            ? l10n.sealBankLabel
            : l10n.sealMatchedLabel,
        excludeSemantics: true,
        child: const Icon(
          Icons.verified_outlined,
          size: 14,
          color: Color(0xFF8A8A92),
        ),
      );
    }
    final (label, color) = switch (source) {
      TransactionSource.manual => (l10n.sourceManual, p.bg),
      TransactionSource.bank => (l10n.sourceBank, p.a2),
      TransactionSource.matched => (l10n.sourceMatched, p.a1),
      TransactionSource.imported => (l10n.sourceImported, p.a3),
      TransactionSource.adjustment => (l10n.sourceAdjustment, p.soft),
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
