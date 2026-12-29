import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/entry.dart';
import '../../../application/navigation.dart';
import '../../../application/providers.dart';
import '../../../application/sharing.dart';
import '../../../domain/model/account.dart';
import '../../../domain/sharing/phone_link.dart';
import '../../../l10n/app_localizations.dart';
import '../../shell.dart';
import '../../theme/palettes.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/done_by.dart';
import '../../widgets/joint_labels.dart';
import '../../widgets/round_icon_button.dart';
import 'conflict_sheet.dart';
import 'pairing_sheet.dart';

/// The joint account on two phones: pair, sync, choose, stop.
class JointScreen extends ConsumerStatefulWidget {
  const JointScreen({super.key, this.accountId});

  final String? accountId;

  @override
  ConsumerState<JointScreen> createState() => _JointScreenState();
}

class _JointScreenState extends ConsumerState<JointScreen> {
  bool _syncing = false;
  bool _busy = false;

  Future<void> _sync(String other) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _syncing = true);
    final outcome = await ref.read(sharingProvider).synchronize();
    if (!mounted) return;
    setState(() => _syncing = false);
    switch (outcome) {
      case SyncOutcome.done:
        showAppToast(context, l10n.jointSynced);
      case SyncOutcome.unreachable:
        showAppToast(
          context,
          l10n.jointNotFoundToast(other),
          kind: AppToastKind.warning,
        );
      case SyncOutcome.stopped || SyncOutcome.updateRequired:
        // The screen says it.
        break;
    }
  }

  Future<void> _stop() async {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.jointStopTitle),
        content: Text(l10n.jointStopBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancelButton),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: p.danger),
            child: Text(l10n.jointStopOk),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(sharingProvider).stop();
    if (mounted) showAppToast(context, l10n.jointStopped);
  }

  Future<void> _showQr(String accountId) =>
      showPairingSheet(context, offering: accountId);

  Future<void> _scan() async {
    if (_busy) return;
    _busy = true;
    final l10n = AppLocalizations.of(context);
    void warn(String message) {
      if (mounted) {
        showAppToast(context, message, kind: AppToastKind.warning);
      }
    }

    try {
      final String? invitation;
      try {
        invitation = await ref.read(qrScannerProvider).scan();
      } on QrScannerUnavailable {
        warn(l10n.jointScannerUnavailable);
        return;
      }
      if (invitation == null || !mounted) return;
      final sharing = ref.read(sharingProvider);
      final PairingAttempt attempt;
      try {
        attempt = await sharing.join(invitation);
      } on Exception {
        await sharing.cancel();
        warn(l10n.jointFailed);
        return;
      }
      if (mounted) await showPairingSheet(context, attempt: attempt);
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final share = ref.watch(sharingStateProvider).value;
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    Account? find(String? id) => accounts.where((a) => a.id == id).firstOrNull;
    final account =
        find(share?.accountId) ??
        find(widget.accountId) ??
        accounts.where((a) => a.kind == AccountKind.joint).firstOrNull;
    final shared = share?.accountId != null;
    final other = otherPersonName(l10n, account);
    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 12, 20, navBarClearance(context)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                RoundIconButton(
                  icon: Icons.arrow_back_rounded,
                  color: p.card,
                  tooltip: l10n.backTooltip,
                  onTap: ref.read(jointOpenProvider.notifier).close,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: shared
                      ? Align(
                          alignment: Alignment.centerRight,
                          child: _StatusPill(share: share!),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              l10n.jointAccountTitle,
              style: TextStyle(
                fontSize: 31,
                fontWeight: FontWeight.w700,
                color: p.ink,
              ),
            ),
            const SizedBox(height: 16),
            if (share != null && !shared && account != null)
              _Intro(
                account: account,
                canScan: ref.watch(qrScannerProvider).supported,
                onShowQr: () => _showQr(account.id),
                onScan: _scan,
              ),
            if (shared) ..._shared(share!, other),
            const SizedBox(height: 16),
            const _WhatIsShared(),
            if (shared) ...[
              const SizedBox(height: 16),
              TextButton(
                onPressed: _stop,
                style: TextButton.styleFrom(
                  foregroundColor: p.danger,
                  minimumSize: const Size(48, 48),
                ),
                child: Text(l10n.jointStop),
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _shared(SharingState share, String other) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final note = TextStyle(fontSize: 11, color: p.textSecondary);
    return [
      _Card(
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: p.a2, shape: BoxShape.circle),
                child: Icon(Icons.devices_rounded, size: 20, color: p.ink),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.jointPhoneOf(other),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: p.ink,
                      ),
                    ),
                    Text(
                      l10n.jointLastSync(
                        lastSyncWhen(
                          l10n,
                          locale,
                          share.lastSync,
                          ref.watch(clockProvider).now(),
                        ),
                      ),
                      style: note,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (share.updateRequired)
            _Notice(
              key: const Key('joint.update'),
              child: Text(l10n.jointUpdate),
            )
          else if (share.unreachable)
            _Notice(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: l10n.jointNotFoundTitle(other),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    TextSpan(text: ' ${l10n.jointNotFoundBody}'),
                    if (share.pending > 0)
                      TextSpan(text: ' ${l10n.jointWaiting(share.pending)}'),
                  ],
                ),
              ),
            ),
          FilledButton(
            onPressed: _syncing ? null : () => _sync(other),
            style: FilledButton.styleFrom(
              backgroundColor: p.a2,
              foregroundColor: p.ink,
              minimumSize: const Size(48, 48),
            ),
            child: Text(
              _syncing ? l10n.jointSyncing : l10n.jointSyncNow,
              textAlign: TextAlign.center,
            ),
          ),
          Text(l10n.jointAutoNote, textAlign: TextAlign.center, style: note),
        ],
      ),
      if (share.disagreements.isNotEmpty) ...[
        const SizedBox(height: 16),
        Text(
          l10n.jointToChoose,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: p.ink,
          ),
        ),
        const SizedBox(height: 8),
        DisagreementList(disagreements: share.disagreements, other: other),
      ],
    ];
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.share});

  final SharingState share;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fine =
        !share.updateRequired &&
        !share.unreachable &&
        share.disagreements.isEmpty;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: fine ? p.a2 : p.a3,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        sharedStatusText(AppLocalizations.of(context), share),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: p.ink,
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: context.palette.card,
      borderRadius: BorderRadius.circular(28),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: children,
    ),
  );
}

class _Notice extends StatelessWidget {
  const _Notice({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: p.a3,
        borderRadius: BorderRadius.circular(16),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(fontSize: 12, height: 1.5, color: p.ink),
        child: child,
      ),
    );
  }
}

/// Not shared yet: what it does, and the two ways to pair.
class _Intro extends StatelessWidget {
  const _Intro({
    required this.account,
    required this.canScan,
    required this.onShowQr,
    required this.onScan,
  });

  final Account account;
  final bool canScan;
  final VoidCallback onShowQr;
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    Widget phone(String name, Color color) => Container(
      width: 58,
      height: 96,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: p.a2,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.ink, width: 2),
      ),
      child: PersonDot(name: name, color: color, size: 32),
    );
    return _Card(
      children: [
        ExcludeSemantics(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 10,
            children: [
              phone(l10n.personMe, p.ink),
              Icon(Icons.swap_horiz_rounded, color: p.ink),
              phone(otherPersonName(l10n, account), p.accent),
            ],
          ),
        ),
        Text(
          l10n.jointIntroTitle,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: p.ink,
          ),
        ),
        Text(
          l10n.jointIntroBody,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, height: 1.5, color: p.textMuted),
        ),
        FilledButton(
          onPressed: onShowQr,
          style: FilledButton.styleFrom(minimumSize: const Size(48, 52)),
          child: Text(l10n.jointShowQr, textAlign: TextAlign.center),
        ),
        if (canScan)
          OutlinedButton(
            onPressed: onScan,
            style: OutlinedButton.styleFrom(minimumSize: const Size(48, 52)),
            child: Text(l10n.jointScan, textAlign: TextAlign.center),
          ),
      ],
    );
  }
}

class _WhatIsShared extends StatelessWidget {
  const _WhatIsShared();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    Widget part(String title, String body) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: p.ink,
          ),
        ),
        Text(
          body,
          style: TextStyle(fontSize: 12, height: 1.5, color: p.textMuted),
        ),
      ],
    );
    return _Card(
      children: [
        part(l10n.jointSharedTitle, l10n.jointSharedBody),
        Divider(height: 1, color: p.line),
        part(l10n.jointPrivateTitle, l10n.jointPrivateBody),
      ],
    );
  }
}
