import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/categories.dart' show useCaseRefProvider;
import '../../../application/entry.dart';
import '../../../application/scheduled.dart';
import '../../../domain/model/account.dart';
import '../../../domain/model/scheduled_payment.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/scheduled_labels.dart';
import '../../widgets/shown_label.dart';
import '../add/add_screen.dart';

/// Every scheduled payment: active by next due date, paused, ended.
class ScheduledScreen extends ConsumerStatefulWidget {
  const ScheduledScreen({super.key});

  @override
  ConsumerState<ScheduledScreen> createState() => _ScheduledScreenState();
}

class _ScheduledScreenState extends ConsumerState<ScheduledScreen> {
  String? _accountId;
  bool _endedOpen = false;

  static int _byDue(ScheduledPayment a, ScheduledPayment b) {
    final c = a.nextDue!.compareTo(b.nextDue!);
    return c != 0 ? c : a.id.compareTo(b.id);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final all =
        ref.watch(scheduledPaymentsProvider).value ??
        const <ScheduledPayment>[];
    final shown = [
      for (final s in all)
        if (_accountId == null || s.accountId == _accountId) s,
    ];
    final ended = shown.where((s) => s.nextDue == null).toList();
    final active = shown.where((s) => s.nextDue != null && s.active).toList()
      ..sort(_byDue);
    final paused = shown.where((s) => s.nextDue != null && !s.active).toList()
      ..sort(_byDue);
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 12, 20, 24 + bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Tooltip(
                  message: l10n.backTooltip,
                  child: Semantics(
                    button: true,
                    label: l10n.backTooltip,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 48,
                        height: 48,
                        alignment: Alignment.center,
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: p.card,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.arrow_back_rounded,
                            color: p.ink,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                l10n.scheduledListTitle,
                style: TextStyle(
                  fontSize: 31,
                  fontWeight: FontWeight.w700,
                  color: p.ink,
                ),
              ),
              const SizedBox(height: 16),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _Pill(
                      key: const Key('scheduledList.account.all'),
                      label: l10n.scheduledAllAccounts,
                      selected: _accountId == null,
                      onTap: () => setState(() => _accountId = null),
                    ),
                    for (final a in accounts) ...[
                      const SizedBox(width: 8),
                      _Pill(
                        key: Key('scheduledList.account.${a.id}'),
                        label: a.shortName,
                        selected: _accountId == a.id,
                        onTap: () => setState(() => _accountId = a.id),
                      ),
                    ],
                  ],
                ),
              ),
              if (active.isNotEmpty)
                _Group(
                  title: l10n.scheduledGroupActive,
                  payments: active,
                  accounts: accounts,
                ),
              if (paused.isNotEmpty)
                _Group(
                  title: l10n.scheduledGroupPaused,
                  payments: paused,
                  accounts: accounts,
                ),
              if (ended.isNotEmpty) ...[
                const SizedBox(height: 20),
                GestureDetector(
                  key: const Key('scheduledList.ended'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _endedOpen = !_endedOpen),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.scheduledGroupEnded,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: p.ink,
                            ),
                          ),
                        ),
                        Icon(
                          _endedOpen
                              ? Icons.expand_less_rounded
                              : Icons.expand_more_rounded,
                          color: p.ink,
                        ),
                      ],
                    ),
                  ),
                ),
                if (_endedOpen)
                  _Card(
                    children: [
                      for (final s in ended)
                        _Row(payment: s, accounts: accounts),
                    ],
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? p.ink : p.card,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: selected ? p.card : p.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({
    required this.title,
    required this.payments,
    required this.accounts,
  });

  final String title;
  final List<ScheduledPayment> payments;
  final List<Account> accounts;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 20),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: p.ink,
            ),
          ),
        ),
        _Card(
          children: [
            for (final s in payments) _Row(payment: s, accounts: accounts),
          ],
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(24),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (n, c) in children.indexed) ...[
            if (n > 0)
              Divider(
                height: 1,
                thickness: 1,
                indent: 16,
                endIndent: 16,
                color: p.bg,
              ),
            c,
          ],
        ],
      ),
    );
  }
}

class _Row extends ConsumerWidget {
  const _Row({required this.payment, required this.accounts});

  final ScheduledPayment payment;
  final List<Account> accounts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final due = payment.nextDue;
    final badge = switch (payment.kind) {
      ScheduledPaymentKind.income || ScheduledPaymentKind.transfer => p.a2,
      ScheduledPaymentKind.subscription => p.a3,
      ScheduledPaymentKind.bill => p.a1,
    };
    final account = accounts
        .where((a) => a.id == payment.accountId)
        .map((a) => a.name)
        .firstOrNull;
    final income = payment.amount.cents > 0;
    final id = payment.id;
    return InkWell(
      key: Key('scheduledList.row.$id'),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => AddScreen(editingScheduled: payment),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: badge, shape: BoxShape.circle),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    due == null ? '' : '${due.day}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      height: 1,
                      color: p.ink,
                    ),
                  ),
                  Text(
                    due == null ? '' : DateFormat.MMM(locale).format(due),
                    style: TextStyle(fontSize: 9, height: 1.1, color: p.ink),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    shownLabel(AppLocalizations.of(context), payment.label),
                    style: TextStyle(fontSize: 14, color: p.ink),
                  ),
                  Text(
                    l10n.scheduledTypeFrequency(
                      scheduledKindLabel(l10n, payment.kind),
                      scheduledFrequencyLabel(l10n, payment.recurrence),
                    ),
                    style: TextStyle(fontSize: 11, color: p.textSecondary),
                  ),
                  if (account != null)
                    Text(
                      payment.shift == null
                          ? account
                          : l10n.scheduledShifted(
                              DateFormat.MMMd(locale)
                                  .format(payment.shift!.from),
                              account,
                            ),
                      style: TextStyle(fontSize: 11, color: p.textSecondary),
                    ),
                ],
              ),
            ),
            Text(
              payment.amount.format(locale, signed: true),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: income ? p.positive : p.ink,
              ),
            ),
            if (due != null)
              Semantics(
                label: l10n.scheduledSwitchTooltip,
                child: Switch(
                  key: Key('scheduledList.row.$id.switch'),
                  value: payment.active,
                  onChanged: (v) => setScheduledPaymentActive(
                    ref.read(useCaseRefProvider),
                    id,
                    v,
                  ),
                ),
              )
            else
              const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }
}
