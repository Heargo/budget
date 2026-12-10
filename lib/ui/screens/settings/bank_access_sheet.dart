import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/bank_access.dart';
import '../../../application/providers.dart';
import '../../../data/banking/key_backup.dart';
import '../../../domain/file_gateway.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/bottom_sheet_scaffold.dart';
import 'bank_help_screen.dart';

/// « Configurer »: generate and back up (or import) the key, share the certificate, enter the id.
Future<void> showBankAccessSheet(
  BuildContext context, {
  bool keyGenerated = false,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (_) => _BankAccessSheet(keyGenerated: keyGenerated),
);

/// The passphrase entry shown under the key buttons.
enum _Panel { none, create, open }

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
  _Panel _panel = _Panel.none;
  bool _busy = false;
  bool _passphraseInvalid = false;
  bool _importFailed = false;
  bool _generateFailed = false;
  PickedFile? _pickedBackup;
  final _passphrase = TextEditingController();
  final _confirmation = TextEditingController();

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
    _passphrase.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  void _openPanel(_Panel panel) {
    _passphrase.clear();
    _confirmation.clear();
    setState(() {
      _panel = panel;
      _passphraseInvalid = false;
      _importFailed = false;
    });
  }

  /// Key made in the app, saved encrypted, then imported in the Keystore.
  Future<void> _submitCreate() async {
    if (!isValidNewPassphrase(_passphrase.text, _confirmation.text)) {
      setState(() => _passphraseInvalid = true);
      return;
    }
    setState(() {
      _busy = true;
      _passphraseInvalid = false;
      _generateFailed = false;
    });
    var saved = false;
    var failed = false;
    try {
      saved = await generateAndBackupKey(ref, _passphrase.text);
    } on Object {
      // Disk, generation or Keystore failure: nothing usable was imported.
      failed = true;
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _generated = saved;
          _generateFailed = failed;
          if (saved) _panel = _Panel.none;
        });
      }
    }
  }

  Future<void> _pickAndImport() async {
    final file = await ref
        .read(fileGatewayProvider)
        .pickFile(extensions: const ['json', 'pem', 'key']);
    if (file == null || !mounted) return;
    setState(() => _importFailed = false);
    switch (detectKeyFile(file.bytes)) {
      case KeyFileKind.backup:
        _pickedBackup = file;
        _openPanel(_Panel.open);
      case KeyFileKind.pem:
        await _import(file);
      case KeyFileKind.invalid:
        setState(() {
          _panel = _Panel.none;
          _importFailed = true;
        });
    }
  }

  Future<void> _import(PickedFile file, {String? passphrase}) async {
    setState(() => _busy = true);
    var imported = false;
    try {
      await importKeyFile(ref, file, passphrase: passphrase);
      imported = true;
    } on Object {
      // Wrong passphrase, not a key, or Keystore failure: nothing imported.
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _importFailed = !imported;
          if (imported) {
            _generated = true;
            // The certificate is already registered at Enable Banking.
            _shared = true;
            _panel = _Panel.none;
            _pickedBackup = null;
          }
        });
      }
    }
  }

  Future<void> _submitOpen() async {
    final file = _pickedBackup;
    if (file != null) await _import(file, passphrase: _passphrase.text);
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

  Widget _passphrasePanel(AppLocalizations l10n) {
    final p = context.palette;
    final creating = _panel == _Panel.create;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            creating
                ? l10n.bankPassphraseCreateHelp
                : l10n.bankPassphraseOpenHelp,
            style: TextStyle(fontSize: 13, color: p.textSecondary),
          ),
          const SizedBox(height: 8),
          TextField(
            key: const Key('bank.passphrase'),
            controller: _passphrase,
            obscureText: true,
            enableSuggestions: false,
            autocorrect: false,
            decoration: InputDecoration(labelText: l10n.bankPassphraseLabel),
          ),
          if (creating)
            TextField(
              key: const Key('bank.passphrase.confirm'),
              controller: _confirmation,
              obscureText: true,
              enableSuggestions: false,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: l10n.bankPassphraseConfirmLabel,
              ),
            ),
          if (_generateFailed)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                l10n.bankGenerateError,
                key: const Key('bank.generate.error'),
                style: TextStyle(fontSize: 13, color: p.ink),
              ),
            ),
          if (_passphraseInvalid)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                l10n.bankPassphraseError,
                key: const Key('bank.passphrase.error'),
                style: TextStyle(fontSize: 13, color: p.ink),
              ),
            ),
          const SizedBox(height: 8),
          FilledButton(
            key: const Key('bank.passphrase.submit'),
            onPressed: _busy ? null : (creating ? _submitCreate : _submitOpen),
            child: _busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n.bankPassphraseSubmit),
          ),
        ],
      ),
    );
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
            Text(
              l10n.bankKeyHelp,
              style: TextStyle(fontSize: 13, color: p.textSecondary),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilledButton(
                  key: const Key('bank.generate'),
                  onPressed: _generated || _busy
                      ? null
                      : () => _openPanel(_Panel.create),
                  child: Text(l10n.bankGenerateButton),
                ),
                OutlinedButton(
                  key: const Key('bank.import'),
                  onPressed: _generated || _busy ? null : _pickAndImport,
                  child: Text(l10n.bankImportButton),
                ),
                if (_generated) ...[
                  Icon(Icons.check_circle_rounded, color: p.accent),
                  Text(
                    l10n.bankKeyGenerated,
                    style: TextStyle(fontSize: 13, color: p.textSecondary),
                  ),
                ],
              ],
            ),
            if (_importFailed)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  l10n.bankImportError,
                  key: const Key('bank.import.error'),
                  style: TextStyle(fontSize: 13, color: p.ink),
                ),
              ),
            if (_panel != _Panel.none && !_generated) _passphrasePanel(l10n),
            step(l10n.bankStepShare),
            Text(
              l10n.bankShareHelp,
              style: TextStyle(fontSize: 13, color: p.textSecondary),
            ),
            TextButton(
              key: const Key('bank.help'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const BankHelpScreen()),
              ),
              child: Text(l10n.bankHelpLink),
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
