import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/entry.dart';
import '../../../application/providers.dart';
import '../../../application/sharing.dart';
import '../../../domain/model/account.dart';
import '../../../domain/model/category.dart';
import '../../../domain/money.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/bottom_sheet_scaffold.dart';
import '../../widgets/joint_labels.dart';

/// Which word the texts about a whole record agree with.
String _record(Disagreement d) => d.isPayment ? 'payment' : 'operation';

/// What the question is about: its row text, then the sheet's explanation.
(String, String) _question(AppLocalizations l10n, Disagreement d) {
  if (d.field == null) {
    final record = _record(d);
    return (
      d.theirsDeleted
          ? l10n.jointConflictDeletedThere(record)
          : l10n.jointConflictDeletedHere(record),
      l10n.jointConflictDeletedSub(record),
    );
  }
  return switch (d.field) {
    'amount' => (l10n.jointConflictAmount, l10n.jointConflictAmountSub),
    'date' || 'start' => (l10n.jointConflictDate, l10n.jointConflictDateSub),
    'label' => (l10n.jointConflictLabel, l10n.jointConflictLabelSub),
    'category' => (l10n.jointConflictCategory, l10n.jointConflictCategorySub),
    'person' => (l10n.jointConflictPerson, l10n.jointConflictPersonSub),
    _ => (l10n.jointConflictOther, l10n.jointConflictOtherSub),
  };
}

String _title(AppLocalizations l10n, Disagreement d) =>
    d.label.isEmpty ? l10n.transferLabel : d.label;

/// The disagreements waiting for a choice.
class DisagreementList extends StatelessWidget {
  const DisagreementList({
    super.key,
    required this.disagreements,
    required this.other,
  });

  final List<Disagreement> disagreements;
  final String other;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final seen = <String>{};
    return Material(
      color: p.card,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (i, d) in disagreements.indexed) ...[
            if (i > 0) Divider(height: 1, color: p.line),
            InkWell(
              // Two fields of one record are two questions.
              key: Key(
                seen.add(d.recordId)
                    ? 'joint.conflict.${d.recordId}'
                    : 'joint.conflict.${d.recordId}.${d.field}',
              ),
              onTap: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) =>
                    _ConflictSheet(disagreement: d, otherName: other),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 64),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Row(
                    spacing: 12,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 2,
                          children: [
                            Text(
                              _title(l10n, d),
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: p.ink,
                              ),
                            ),
                            Text(
                              _question(l10n, d).$1,
                              style: TextStyle(
                                fontSize: 11,
                                color: p.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: p.iconMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The two versions side by side; nothing is preselected.
class _ConflictSheet extends ConsumerStatefulWidget {
  const _ConflictSheet({required this.disagreement, required this.otherName});

  final Disagreement disagreement;
  final String otherName;

  @override
  ConsumerState<_ConflictSheet> createState() => _ConflictSheetState();
}

class _ConflictSheetState extends ConsumerState<_ConflictSheet> {
  bool? _keepMine;
  bool _busy = false;

  Future<void> _apply() async {
    final l10n = AppLocalizations.of(context);
    final keepMine = _keepMine;
    if (keepMine == null) {
      showAppToast(context, l10n.jointChooseFirst, kind: AppToastKind.warning);
      return;
    }
    setState(() => _busy = true);
    final sharing = ref.read(sharingProvider);
    await sharing.settle(widget.disagreement.id, keepMine: keepMine);
    final outcome = await sharing.synchronize();
    if (!mounted) return;
    showAppToast(
      context,
      outcome == SyncOutcome.done
          ? l10n.jointChoiceApplied
          : l10n.jointChoiceKept,
    );
    Navigator.of(context).pop();
  }

  /// The value of one version, as shown.
  String _value(
    AppLocalizations l10n,
    DisagreementVersion? version, {
    required bool deleted,
    required bool mine,
  }) {
    final d = widget.disagreement;
    final field = d.field;
    if (field == null) {
      return deleted
          ? l10n.jointDeleteIt(_record(d))
          : l10n.jointKeepIt(_record(d));
    }
    final locale = Localizations.localeOf(context).languageCode;
    final value = version?.value;
    final date = version?.date;
    switch (field) {
      case 'amount':
        return version?.amount?.abs().format(locale) ?? '';
      case 'openingBalance' || 'monthlyBudget':
        return value is int ? Money(value).format(locale) : l10n.jointNone;
      case 'date' || 'start':
        return date == null ? '' : DateFormat.yMMMd(locale).format(date);
      case 'label':
        final label = version?.label ?? '';
        return label.isEmpty ? l10n.transferLabel : label;
      case 'category':
        final categories =
            ref.watch(categoriesProvider).value ?? const <Category>[];
        return categories.where((c) => c.id == value).firstOrNull?.name ??
            l10n.jointNone;
      case 'person':
        final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
        final person = [for (final a in accounts) ...a.people]
            .where((p) => p.id == value)
            .firstOrNull;
        return person == null || person.name.isEmpty
            ? l10n.jointNone
            : person.name;
      case 'active':
        return value == true ? l10n.jointOn : l10n.jointOff;
    }
    if (value is Map) {
      final day = DateTime.tryParse('${value['to'] ?? value['until']}');
      return day == null
          ? '${value['count'] ?? l10n.jointNone}'
          : DateFormat.yMMMd(locale).format(day);
    }
    return value == null ? l10n.jointNone : '$value';
  }

  String _changed(
    AppLocalizations l10n,
    DisagreementVersion? version, {
    required bool deleted,
  }) {
    final when = changedWhen(
      l10n,
      Localizations.localeOf(context).languageCode,
      version?.changedAt,
      ref.watch(clockProvider).now(),
    );
    final text = deleted
        ? l10n.jointDeleted(_record(widget.disagreement), when)
        : widget.disagreement.field == null && !widget.disagreement.isPayment
        ? l10n.jointChangedRecord(when)
        : l10n.jointChanged(when);
    return text.trim();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final d = widget.disagreement;
    Widget option({required bool mine}) {
      final version = mine ? d.mine : d.theirs;
      final deleted = mine ? d.mineDeleted : d.theirsDeleted;
      final selected = _keepMine == mine;
      return Expanded(
        child: Semantics(
          key: Key('joint.choice.${mine ? 'mine' : 'theirs'}'),
          container: true,
          button: true,
          inMutuallyExclusiveGroup: true,
          checked: selected,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _keepMine = mine),
            child: Container(
              constraints: const BoxConstraints(minHeight: 124),
              padding: const EdgeInsets.all(14),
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
                spacing: 6,
                children: [
                  Text(
                    mine ? l10n.jointThisPhone : widget.otherName,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: p.textMuted,
                    ),
                  ),
                  Text(
                    _value(l10n, version, deleted: deleted, mine: mine),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: p.ink,
                    ),
                  ),
                  Text(
                    _changed(l10n, version, deleted: deleted),
                    style: TextStyle(fontSize: 11, color: p.textMuted),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return BottomSheetScaffold(
      title: _title(l10n, d),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            Text(
              _question(l10n, d).$2,
              style: TextStyle(fontSize: 12, height: 1.5, color: p.textMuted),
            ),
            Semantics(
              container: true,
              explicitChildNodes: true,
              label: l10n.jointVersions,
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [option(mine: true), option(mine: false)],
                ),
              ),
            ),
            FilledButton(
              onPressed: _busy ? null : _apply,
              style: FilledButton.styleFrom(
                backgroundColor: _keepMine == null ? p.iconMuted : p.ink,
                minimumSize: const Size(48, 52),
              ),
              child: Text(l10n.jointKeep, textAlign: TextAlign.center),
            ),
            Text(
              l10n.jointChoiceBoth,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: p.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
