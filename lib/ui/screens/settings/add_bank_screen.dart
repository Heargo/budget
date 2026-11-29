import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/accounts.dart';
import '../../../application/bank_connection.dart';
import '../../../application/categories.dart' show useCaseRefProvider;
import '../../../application/entry.dart' show accountsProvider;
import '../../../data/banking/enable_banking_client.dart';
import '../../../domain/budget_error.dart';
import '../../../domain/model/account.dart';
import '../../../domain/model/color_ref.dart';
import '../../../domain/money.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';

/// « Ajouter une banque »: pick the bank, consent in the browser, then link
/// each bank account to an app account.
class AddBankScreen extends ConsumerStatefulWidget {
  const AddBankScreen({super.key});

  @override
  ConsumerState<AddBankScreen> createState() => _AddBankScreenState();
}

class _AddBankScreenState extends ConsumerState<AddBankScreen> {
  List<Aspsp>? _banks;
  BankSession? _session;
  bool _connecting = false;
  bool _stateError = false;
  bool _failed = false;
  String _query = '';
  final Map<String, String> _links = {};

  @override
  void initState() {
    super.initState();
    _loadBanks();
  }

  Future<void> _loadBanks() async {
    try {
      final banks = await ref.read(bankConnectionProvider).listBanks();
      if (mounted) setState(() => _banks = banks);
    } on BudgetError {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _connect(Aspsp bank) async {
    setState(() {
      _connecting = true;
      _failed = false;
      _stateError = false;
    });
    try {
      final session = await ref.read(bankConnectionProvider).connect(bank);
      if (mounted) setState(() => _session = session);
    } on BankStateMismatch {
      if (mounted) setState(() => _stateError = true);
    } on BudgetError {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _connecting = false);
    }
  }

  Future<void> _save() async {
    final navigator = Navigator.of(context);
    await ref.read(bankConnectionProvider).linkAccounts(_links);
    ref.invalidate(bankValidUntilProvider);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final session = _session;
    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        backgroundColor: p.bg,
        title: Text(
          session == null ? l10n.bankAddTitle : l10n.bankLinkTitle,
          style: TextStyle(fontWeight: FontWeight.w700, color: p.ink),
        ),
      ),
      body: SafeArea(
        child: _connecting
            ? const Center(child: CircularProgressIndicator())
            : session == null
            ? _bankList(context)
            : _LinkForm(
                session: session,
                links: _links,
                onChanged: () => setState(() {}),
                onSave: _save,
              ),
      ),
    );
  }

  Widget _bankList(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final banks = _banks;
    final shown = [
      for (final b in banks ?? const <Aspsp>[])
        if (b.name.toLowerCase().contains(_query.trim().toLowerCase())) b,
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const Key('bank.search'),
            decoration: InputDecoration(
              labelText: l10n.bankSearchLabel,
              prefixIcon: const Icon(Icons.search_rounded),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
          if (_stateError || _failed)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                _stateError
                    ? l10n.bankConnectErrorState
                    : l10n.bankConnectError,
                key: const Key('bank.connect.error'),
                style: TextStyle(fontSize: 13, color: p.ink),
              ),
            ),
          const SizedBox(height: 8),
          Expanded(
            child: banks == null && !_failed
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    children: [
                      for (final b in shown)
                        ListTile(
                          key: Key('bank.item.${b.name}'),
                          title: Text(
                            b.name,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: p.ink,
                            ),
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => _connect(b),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// One row per bank account: a menu to pick the app account (or a new one).
class _LinkForm extends ConsumerWidget {
  const _LinkForm({
    required this.session,
    required this.links,
    required this.onChanged,
    required this.onSave,
  });

  final BankSession session;
  final Map<String, String> links;
  final VoidCallback onChanged;
  final VoidCallback onSave;

  Future<void> _createAccount(
    BuildContext context,
    WidgetRef ref,
    String uid,
  ) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _NewAccountDialog(),
    );
    if (name == null) return;
    final account = await addAccount(
      ref.read(useCaseRefProvider),
      name: name,
      shortName: name,
      kind: AccountKind.current,
      number: '',
      colorRef: const ColorRef.palette(0),
      currentBalance: const Money(0),
    );
    links[uid] = account.id;
    onChanged();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    String nameOf(String id) =>
        accounts.where((a) => a.id == id).firstOrNull?.name ?? '';
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Text(
          l10n.bankLinkHelp,
          style: TextStyle(fontSize: 13, color: p.textSecondary),
        ),
        const SizedBox(height: 12),
        for (final a in session.accounts)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    a.uid,
                    style: TextStyle(fontWeight: FontWeight.w600, color: p.ink),
                  ),
                ),
                PopupMenuButton<String>(
                  key: Key('bank.link.${a.uid}'),
                  onSelected: (id) {
                    if (id == 'new') {
                      _createAccount(context, ref, a.uid);
                    } else {
                      links[a.uid] = id;
                      onChanged();
                    }
                  },
                  itemBuilder: (_) => [
                    for (final acc in accounts)
                      PopupMenuItem(
                        key: Key('bank.link.${a.uid}.${acc.id}'),
                        value: acc.id,
                        child: Text(acc.name),
                      ),
                    PopupMenuItem(
                      key: Key('bank.link.${a.uid}.new'),
                      value: 'new',
                      child: Text(l10n.bankLinkNewAccount),
                    ),
                  ],
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 14,
                    ),
                    child: Text(
                      links[a.uid] == null
                          ? l10n.bankLinkUnlinked
                          : nameOf(links[a.uid]!),
                      style: TextStyle(color: p.textSecondary),
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        SizedBox(
          height: 52,
          child: FilledButton(
            key: const Key('bank.link.save'),
            onPressed: onSave,
            child: Text(l10n.bankLinkSave),
          ),
        ),
      ],
    );
  }
}

class _NewAccountDialog extends StatefulWidget {
  const _NewAccountDialog();

  @override
  State<_NewAccountDialog> createState() => _NewAccountDialogState();
}

class _NewAccountDialogState extends State<_NewAccountDialog> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.bankLinkNewAccount),
      content: TextField(
        key: const Key('bank.newAccount.name'),
        controller: _name,
        autofocus: true,
        decoration: InputDecoration(labelText: l10n.bankNewAccountName),
        onChanged: (_) => setState(() {}),
      ),
      actions: [
        TextButton(
          key: const Key('bank.newAccount.save'),
          onPressed: _name.text.trim().isEmpty
              ? null
              : () => Navigator.of(context).pop(_name.text.trim()),
          child: Text(l10n.bankNewAccountSave),
        ),
      ],
    );
  }
}
