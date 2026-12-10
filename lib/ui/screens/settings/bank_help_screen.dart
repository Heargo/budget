import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/providers.dart';
import '../../../domain/auth_browser.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/app_toast.dart';
import 'add_bank_screen.dart';
import 'bank_access_sheet.dart';

const _steps = 6;
final _controlPanel = Uri.parse('https://enablebanking.com/cp');

/// Réglages › Comment connecter ma banque ?: static, localized guide to the
/// Enable Banking setup. Progress is not saved: it starts over on each opening.
class BankHelpScreen extends ConsumerStatefulWidget {
  const BankHelpScreen({super.key});

  @override
  ConsumerState<BankHelpScreen> createState() => _BankHelpScreenState();
}

class _BankHelpScreenState extends ConsumerState<BankHelpScreen> {
  final _done = <int>{};
  int? _open = 1;
  int? _openFaq;

  void _toggle(int n) => setState(() => _open = _open == n ? null : n);

  void _finish(int n) => setState(() {
    _done.add(n);
    _open = n < _steps ? n + 1 : null;
  });

  Future<void> _copy(String url, String message) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (mounted) showAppToast(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final titles = [
      l10n.bankHelpStep1Title,
      l10n.bankHelpStep2Title,
      l10n.bankHelpStep3Title,
      l10n.bankHelpStep4Title,
      l10n.bankHelpStep5Title,
      l10n.bankHelpStep6Title,
    ];
    final wheres = [
      l10n.bankHelpStep1Where,
      l10n.bankHelpStep2Where,
      l10n.bankHelpStep3Where,
      l10n.bankHelpStep4Where,
      l10n.bankHelpStep5Where,
      l10n.bankHelpStep6Where,
    ];
    final bodies = [
      l10n.bankHelpStep1Body,
      l10n.bankHelpStep2Body,
      l10n.bankHelpStep3Body,
      l10n.bankHelpStep4Body,
      l10n.bankHelpStep5Body,
      l10n.bankHelpStep6Body,
    ];
    final actions = <int, (String, VoidCallback)>{
      1: (
        l10n.bankHelpStep1Action,
        () => ref.read(authBrowserProvider).openLink(_controlPanel),
      ),
      2: (l10n.bankHelpStep2Action, () => showBankAccessSheet(context)),
      5: (l10n.bankHelpStep5Action, () => showBankAccessSheet(context)),
      6: (
        l10n.bankHelpStep6Action,
        () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const AddBankScreen())),
      ),
    };
    final faqs = [
      (l10n.bankHelpFaq1Q, l10n.bankHelpFaq1A),
      (l10n.bankHelpFaq2Q, l10n.bankHelpFaq2A),
      (l10n.bankHelpFaq3Q, l10n.bankHelpFaq3A),
      (l10n.bankHelpFaq4Q, l10n.bankHelpFaq4A),
      (l10n.bankHelpFaq5Q, l10n.bankHelpFaq5A),
    ];
    final fields = [
      l10n.bankHelpField1,
      l10n.bankHelpField2,
      l10n.bankHelpField3,
      l10n.bankHelpField4,
    ];
    final copyFields = [
      (
        'redirect',
        l10n.bankHelpField5,
        bankRedirectUrl,
        l10n.bankHelpCopiedRedirect,
      ),
      (
        'privacy',
        l10n.bankHelpField6,
        bankPrivacyUrl,
        l10n.bankHelpCopiedPrivacy,
      ),
      ('terms', l10n.bankHelpField7, bankTermsUrl, l10n.bankHelpCopiedTerms),
    ];

    Widget copyRow(String id, String label, String url, String toast) =>
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: TextStyle(fontSize: 13, color: p.ink)),
                    Text(
                      url,
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                  ],
                ),
              ),
              TextButton(
                key: Key('bankHelp.copy.$id'),
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: () => _copy(url, toast),
                child: Text(l10n.bankHelpCopy),
              ),
            ],
          ),
        );

    Widget stepBody(int n) {
      final action = actions[n];
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              wheres[n - 1],
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: p.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            Text(bodies[n - 1], style: TextStyle(fontSize: 13, color: p.ink)),
            if (n == 3) ...[
              const SizedBox(height: 6),
              for (final f in fields)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '• $f',
                    style: TextStyle(fontSize: 13, color: p.ink),
                  ),
                ),
              for (final c in copyFields) copyRow(c.$1, c.$2, c.$3, c.$4),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '• ${l10n.bankHelpField8}',
                  style: TextStyle(fontSize: 13, color: p.ink),
                ),
              ),
            ],
            if (n == 4)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: p.soft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  l10n.bankHelpStep4Tip,
                  style: TextStyle(fontSize: 13, color: p.ink),
                ),
              ),
            if (action != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: OutlinedButton(
                  key: Key('bankHelp.step.$n.action'),
                  onPressed: action.$2,
                  child: Text(action.$1),
                ),
              ),
            const SizedBox(height: 10),
            FilledButton(
              key: Key('bankHelp.step.$n.done'),
              onPressed: () => _finish(n),
              child: Text(l10n.bankHelpDone),
            ),
          ],
        ),
      );
    }

    Widget header({
      required Key key,
      required Widget leading,
      required String title,
      required bool open,
      required VoidCallback onTap,
    }) => InkWell(
      key: key,
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              leading,
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: p.ink,
                  ),
                ),
              ),
              Icon(
                open
                    ? Icons.keyboard_arrow_up_rounded
                    : Icons.keyboard_arrow_down_rounded,
                color: p.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );

    Widget card(Widget child) => Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(20),
      ),
      child: child,
    );

    final count = _done.length;
    return Scaffold(
      key: const Key('bankHelp'),
      backgroundColor: p.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 20, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: MaterialLocalizations.of(context)
                        .backButtonTooltip,
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: Icon(Icons.arrow_back_rounded, color: p.ink),
                  ),
                  Expanded(
                    child: Text(
                      l10n.bankHelpTitle,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: p.ink,
                      ),
                    ),
                  ),
                  Text(
                    count == _steps
                        ? l10n.bankHelpComplete
                        : l10n.bankHelpProgress(count),
                    key: const Key('bankHelp.progress'),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: p.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: p.soft,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        l10n.bankHelpIntro,
                        style: TextStyle(fontSize: 13, color: p.ink),
                      ),
                    ),
                    for (var n = 1; n <= _steps; n++)
                      card(
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            header(
                              key: Key('bankHelp.step.$n'),
                              leading: CircleAvatar(
                                radius: 14,
                                backgroundColor: _done.contains(n)
                                    ? p.accent
                                    : p.a2,
                                child: _done.contains(n)
                                    ? Icon(
                                        Icons.check_rounded,
                                        size: 18,
                                        color: p.ink,
                                      )
                                    : Text(
                                        '$n',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: p.ink,
                                        ),
                                      ),
                              ),
                              title: titles[n - 1],
                              open: _open == n,
                              onTap: () => _toggle(n),
                            ),
                            if (_open == n) stepBody(n),
                          ],
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
                      child: Text(
                        l10n.bankHelpFaqTitle,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: p.ink,
                        ),
                      ),
                    ),
                    for (var i = 0; i < faqs.length; i++)
                      card(
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            header(
                              key: Key('bankHelp.faq.${i + 1}'),
                              leading: Icon(
                                Icons.help_outline_rounded,
                                color: p.ink,
                              ),
                              title: faqs[i].$1,
                              open: _openFaq == i,
                              onTap: () => setState(
                                () => _openFaq = _openFaq == i ? null : i,
                              ),
                            ),
                            if (_openFaq == i)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  0,
                                  16,
                                  16,
                                ),
                                child: Text(
                                  faqs[i].$2,
                                  style: TextStyle(fontSize: 13, color: p.ink),
                                ),
                              ),
                          ],
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                      child: Text(
                        l10n.bankHelpFooter,
                        style: TextStyle(fontSize: 12, color: p.textSecondary),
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
