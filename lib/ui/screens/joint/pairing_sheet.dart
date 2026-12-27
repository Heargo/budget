import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

import '../../../application/entry.dart';
import '../../../application/sharing.dart';
import '../../../domain/model/account.dart';
import '../../../domain/sharing/phone_link.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/bottom_sheet_scaffold.dart';

/// Pairs with the other phone: this one shows the QR code of the account
/// [offering], or it scanned one and goes on with [attempt].
Future<void> showPairingSheet(
  BuildContext context, {
  String? offering,
  PairingAttempt? attempt,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (_) => _PairingSheet(offering: offering, attempt: attempt),
);

enum _Step { qr, code, confirming, finishing, merge }

class _PairingSheet extends ConsumerStatefulWidget {
  const _PairingSheet({this.offering, this.attempt});

  final String? offering;
  final PairingAttempt? attempt;

  @override
  ConsumerState<_PairingSheet> createState() => _PairingSheetState();
}

class _PairingSheetState extends ConsumerState<_PairingSheet> {
  late final Sharing _sharing = ref.read(sharingProvider);
  late PairingAttempt? _attempt = widget.attempt;
  late _Step _step = widget.attempt == null ? _Step.qr : _Step.code;
  StreamSubscription<PairingAttempt>? _requests;
  String? _invitation;
  bool _closed = false;

  // Where to put the account (the phone that scanned).
  String? _into;
  UnionSummary? _summary;
  bool _notFound = false;
  bool _uniting = false;

  bool get _host => widget.offering != null;

  @override
  void initState() {
    super.initState();
    final offering = widget.offering;
    if (offering != null) _offer(offering);
  }

  Future<void> _offer(String accountId) async {
    _requests = _sharing.pairingRequests.listen((attempt) {
      if (mounted && _step == _Step.qr) {
        setState(() {
          _attempt = attempt;
          _step = _Step.code;
        });
      } else {
        attempt.reject();
      }
    });
    try {
      await _sharing.offer(accountId);
    } on Object {
      if (mounted) {
        _close(AppLocalizations.of(context).jointFailed, warning: true);
      }
      return;
    }
    if (mounted) setState(() => _invitation = _sharing.invitation);
  }

  @override
  void dispose() {
    _requests?.cancel();
    // Kept when the account is shared.
    _sharing.cancel().catchError((Object _) {
      // The app is closing.
    });
    super.dispose();
  }

  void _close(String message, {bool warning = false}) {
    if (_closed) return;
    _closed = true;
    showAppToast(
      context,
      message,
      kind: warning ? AppToastKind.warning : AppToastKind.success,
    );
    Navigator.of(context).pop();
  }

  Future<void> _confirm() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _step = _Step.confirming);
    final confirmed = await _sharing.confirm(_attempt!);
    if (!mounted) return;
    if (!confirmed) {
      _close(l10n.jointCancelled, warning: true);
      return;
    }
    if (_host) {
      setState(() => _step = _Step.finishing);
      return;
    }
    _into = _jointAccounts().firstOrNull?.id;
    setState(() => _step = _Step.merge);
    await _preview();
  }

  Future<void> _reject() async {
    final l10n = AppLocalizations.of(context);
    await _sharing.reject(_attempt!);
    if (mounted) _close(l10n.jointCancelled, warning: true);
  }

  List<Account> _jointAccounts() => [
    for (final a in ref.read(accountsProvider).value ?? const <Account>[])
      if (a.kind == AccountKind.joint) a,
  ];

  Future<void> _preview() async {
    final into = _into;
    UnionSummary? summary;
    try {
      summary = await _sharing.preview(accountId: into);
    } on Exception {
      summary = null;
    }
    if (!mounted || into != _into) return;
    setState(() {
      // The names of the other phone outlive a failed count.
      _summary = summary ?? _summary;
      _notFound = summary == null;
    });
  }

  void _choose(String? accountId) {
    if (accountId == _into) return;
    setState(() => _into = accountId);
    _preview();
  }

  String get _otherName {
    final name = _summary?.otherName ?? '';
    return name.isEmpty ? AppLocalizations.of(context).personOther : name;
  }

  Future<void> _unite() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _uniting = true;
      _notFound = false;
    });
    try {
      final summary = await _sharing.unite(accountId: _into);
      _summary = summary;
      if (mounted) _close(l10n.jointShared(_otherName));
    } on Object {
      if (!mounted) return;
      setState(() {
        _uniting = false;
        _notFound = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final share = ref.watch(sharingStateProvider).value;
    ref.watch(accountsProvider);
    // The phone that showed the code learns of the share when it is done.
    if (_step == _Step.finishing && share?.accountId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _closed) return;
        final accounts = ref.read(accountsProvider).value ?? const <Account>[];
        final account = accounts
            .where((a) => a.id == share!.accountId)
            .firstOrNull;
        final other = account == null
            ? l10n.personOther
            : _personName(l10n, account);
        _close(l10n.jointShared(other));
      });
    }
    final (title, sub) = switch (_step) {
      _Step.qr => (l10n.jointQrTitle, l10n.jointQrSub),
      _Step.code ||
      _Step.confirming => (l10n.jointCodeTitle, l10n.jointCodeSub),
      _Step.finishing => (l10n.jointFinishingTitle, l10n.jointFinishingSub),
      _Step.merge => (l10n.jointMergeTitle, _mergeSub(l10n)),
    };
    final p = context.palette;
    return BottomSheetScaffold(
      title: title,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            Text(
              sub,
              style: TextStyle(fontSize: 12, height: 1.5, color: p.textMuted),
            ),
            ...switch (_step) {
              _Step.qr => _qr(l10n),
              _Step.code || _Step.confirming => _code(l10n),
              _Step.finishing => const [
                Center(child: CircularProgressIndicator()),
              ],
              _Step.merge => _merge(l10n),
            },
          ],
        ),
      ),
    );
  }

  String _personName(AppLocalizations l10n, Account account) {
    final other = account.people
        .where((p) => p.id != account.myPersonId)
        .firstOrNull;
    return other == null || other.name.isEmpty ? l10n.personOther : other.name;
  }

  List<Widget> _qr(AppLocalizations l10n) {
    final p = context.palette;
    final invitation = _invitation;
    return [
      Center(
        child: Container(
          width: 232,
          height: 232,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(24),
          ),
          child: invitation == null
              ? const Center(child: CircularProgressIndicator())
              : Semantics(
                  key: const Key('joint.qr'),
                  image: true,
                  label: l10n.jointQrSemantics,
                  child: CustomPaint(
                    painter: _QrPainter(invitation, p.ink),
                    child: const SizedBox.expand(),
                  ),
                ),
        ),
      ),
      Text(
        l10n.jointQrWaiting,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 11, color: p.textSecondary),
      ),
    ];
  }

  List<Widget> _code(AppLocalizations l10n) {
    final p = context.palette;
    final code = _attempt?.code ?? '';
    final waiting = _step == _Step.confirming;
    const size = Size(48, 52);
    return [
      Container(
        padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 12),
        decoration: BoxDecoration(
          color: p.a2,
          borderRadius: BorderRadius.circular(24),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            code.length == 6
                ? '${code.substring(0, 3)} ${code.substring(3)}'
                : code,
            style: TextStyle(
              fontSize: 38,
              fontWeight: FontWeight.w700,
              letterSpacing: 2,
              color: p.ink,
            ),
          ),
        ),
      ),
      Row(
        spacing: 8,
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: waiting ? null : _reject,
              style: OutlinedButton.styleFrom(minimumSize: size),
              child: Text(l10n.jointCodeNo, textAlign: TextAlign.center),
            ),
          ),
          Expanded(
            child: FilledButton(
              onPressed: waiting ? null : _confirm,
              style: FilledButton.styleFrom(minimumSize: size),
              child: Text(l10n.jointCodeYes, textAlign: TextAlign.center),
            ),
          ),
        ],
      ),
    ];
  }

  String _mergeSub(AppLocalizations l10n) {
    final summary = _summary;
    if (summary == null) return '';
    final first = l10n.jointMergeSub(_otherName, summary.accountName);
    return _jointAccounts().isEmpty
        ? first
        : '$first ${l10n.jointMergeSubKnown}';
  }

  List<Widget> _merge(AppLocalizations l10n) {
    final p = context.palette;
    final accounts = _jointAccounts();
    final summary = _summary;
    final current = accounts.where((a) => a.id == _into).firstOrNull;
    return [
      Semantics(
        container: true,
        explicitChildNodes: true,
        label: l10n.jointAccountsGroup,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            for (final (i, a) in accounts.indexed)
              _Choice(
                key: Key(
                  i == 0 ? 'joint.into.same' : 'joint.into.same.${a.id}',
                ),
                title: l10n.jointMergeWith(a.name),
                subtitle: [
                  if (a.number.isNotEmpty) '•• ${a.number}',
                  l10n.jointMergeWithSub,
                ].join(' · '),
                selected: _into == a.id,
                onTap: () => _choose(a.id),
              ),
            _Choice(
              key: const Key('joint.into.new'),
              title: l10n.jointMergeNew,
              subtitle: accounts.isEmpty
                  ? ''
                  : l10n.jointMergeNewSub((current ?? accounts.first).name),
              selected: _into == null,
              onTap: () => _choose(null),
            ),
          ],
        ),
      ),
      if (summary != null && !_notFound)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              if (_into != null)
                _sum('merged', l10n.jointSumMerged, summary.merged),
              _sum(
                'received',
                l10n.jointSumReceived(_otherName),
                summary.received,
              ),
              if (_into != null)
                _sum('sent', l10n.jointSumSent(_otherName), summary.sent),
            ],
          ),
        ),
      if (_notFound)
        Text(
          l10n.jointNotFoundToast(_otherName),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: p.negative,
          ),
        ),
      FilledButton(
        onPressed: _uniting ? null : _unite,
        style: FilledButton.styleFrom(minimumSize: const Size(48, 52)),
        child: Text(l10n.jointShareButton, textAlign: TextAlign.center),
      ),
    ];
  }

  Widget _sum(String name, String label, int count) {
    final p = context.palette;
    return Padding(
      key: Key('joint.sum.$name'),
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 12, color: p.textMuted),
            ),
          ),
          Text(
            '$count',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: p.ink,
            ),
          ),
        ],
      ),
    );
  }
}

/// One radio choice of where to put the account.
class _Choice extends StatelessWidget {
  const _Choice({
    super.key,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? p.a2 : p.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? p.ink : Colors.transparent,
              width: 2,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 2,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: p.ink,
                ),
              ),
              if (subtitle.isNotEmpty)
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 11, color: p.textMuted),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  _QrPainter(this.data, this.color);

  final String data;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final image = QrImage(
      QrCode.fromData(data: data, errorCorrectLevel: QrErrorCorrectLevel.M),
    );
    final side = size.shortestSide / image.moduleCount;
    final paint = Paint()
      ..color = color
      ..isAntiAlias = false;
    for (var row = 0; row < image.moduleCount; row++) {
      for (var col = 0; col < image.moduleCount; col++) {
        if (!image.isDark(row, col)) continue;
        canvas.drawRect(
          Rect.fromLTWH(col * side, row * side, side, side),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.data != data || old.color != color;
}
