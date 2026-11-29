import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/bank_access.dart';
import '../../../application/providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/bottom_sheet_scaffold.dart';

/// « Configurer »: generate the key, share the certificate, enter the id.
Future<void> showBankAccessSheet(
  BuildContext context, {
  bool keyGenerated = false,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (_) => _BankAccessSheet(keyGenerated: keyGenerated),
);

class _BankAccessSheet extends ConsumerStatefulWidget {
  const _BankAccessSheet({required this.keyGenerated});

  final bool keyGenerated;

  @override
  ConsumerState<_BankAccessSheet> createState() => _BankAccessSheetState();
}

class _BankAccessSheetState extends ConsumerState<_BankAccessSheet> {
  final _controller = TextEditingController();
  late bool _generated = widget.keyGenerated;
  bool _shared = false;
  bool _invalid = false;

  @override
  void initState() {
    super.initState();
    _checkExistingKey();
  }

  /// A key already there is only replaced through « Régénérer la clé ».
  Future<void> _checkExistingKey() async {
    try {
      final exists = await ref.read(bankingKeyProvider).exists();
      if (exists && mounted) setState(() => _generated = true);
    } on Object {
      // Unknown state: leave the generate button available.
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    await generateBankingKey(ref);
    if (mounted) setState(() => _generated = true);
  }

  Future<void> _share() async {
    await shareBankingCertificate(ref);
    if (mounted) setState(() => _shared = true);
  }

  Future<void> _save() async {
    final ok = await saveApplicationId(ref, _controller.text);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
    } else {
      setState(() => _invalid = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    Widget step(String text) => Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 6),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: p.ink,
        ),
      ),
    );
    return BottomSheetScaffold(
      title: l10n.bankConfigureTitle,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            step(l10n.bankStepGenerate),
            Row(
              children: [
                FilledButton(
                  key: const Key('bank.generate'),
                  onPressed: _generated ? null : _generate,
                  child: Text(l10n.bankGenerateButton),
                ),
                if (_generated) ...[
                  const SizedBox(width: 12),
                  Icon(Icons.check_circle_rounded, color: p.accent),
                  const SizedBox(width: 4),
                  Text(
                    l10n.bankKeyGenerated,
                    style: TextStyle(fontSize: 13, color: p.textSecondary),
                  ),
                ],
              ],
            ),
            step(l10n.bankStepShare),
            Text(
              l10n.bankShareHelp,
              style: TextStyle(fontSize: 13, color: p.textSecondary),
            ),
            const SizedBox(height: 8),
            FilledButton(
              key: const Key('bank.share'),
              onPressed: _generated ? _share : null,
              child: Text(l10n.bankShareButton),
            ),
            step(l10n.bankStepAppId),
            TextField(
              key: const Key('bank.appId'),
              controller: _controller,
              enabled: _shared,
              decoration: InputDecoration(labelText: l10n.bankAppIdLabel),
              onChanged: (_) {
                if (_invalid) setState(() => _invalid = false);
              },
            ),
            if (_invalid)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  l10n.bankAppIdInvalid,
                  key: const Key('bank.appId.error'),
                  style: TextStyle(fontSize: 13, color: p.ink),
                ),
              ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                key: const Key('bank.save'),
                onPressed: _shared ? _save : null,
                child: Text(l10n.bankSaveButton),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks before replacing the key; true once the new key is generated.
Future<bool> confirmRegenerateKey(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l10n.bankRegenerateTitle),
      content: Text(l10n.bankRegenerateBody),
      actions: [
        TextButton(
          key: const Key('bank.regenerate.cancel'),
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(l10n.cancelButton),
        ),
        TextButton(
          key: const Key('bank.regenerate.confirm'),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(l10n.bankRegenerateConfirm),
        ),
      ],
    ),
  );
  if (confirmed != true) return false;
  await regenerateBankingKey(ref);
  return true;
}
