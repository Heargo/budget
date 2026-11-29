import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/app_log.dart';
import '../../../domain/log_entry.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/app_toast.dart';

/// Réglages › Journal: the application journal, newest first.
class LogScreen extends ConsumerStatefulWidget {
  const LogScreen({super.key});

  @override
  ConsumerState<LogScreen> createState() => _LogScreenState();
}

class _LogScreenState extends ConsumerState<LogScreen> {
  List<LogEntry>? _entries;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final entries = await ref.read(appLogProvider).entries();
    if (mounted) setState(() => _entries = entries);
  }

  Future<void> _export() async {
    final saved = await ref.read(exportLogProvider)();
    if (saved && mounted) {
      showAppToast(context, AppLocalizations.of(context).logExported);
    }
  }

  Future<void> _clear() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.logClearTitle),
        actions: [
          TextButton(
            key: const Key('log.clear.cancel'),
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancelButton),
          ),
          TextButton(
            key: const Key('log.clear.confirm'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.logClearConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(appLogProvider).clear();
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final stamp = DateFormat.yMd(locale).add_Hms();
    final entries = _entries;

    String levelLabel(LogLevel level) => switch (level) {
      LogLevel.info => l10n.logLevelInfo,
      LogLevel.warning => l10n.logLevelWarning,
      LogLevel.error => l10n.logLevelError,
    };
    Color levelColor(LogLevel level) => switch (level) {
      LogLevel.info => p.a2,
      LogLevel.warning => p.a3,
      LogLevel.error => p.negative,
    };

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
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
                      l10n.logTitle,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: p.ink,
                      ),
                    ),
                  ),
                  TextButton(
                    key: const Key('log.export'),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: entries == null || entries.isEmpty
                        ? null
                        : _export,
                    child: Text(l10n.logExport),
                  ),
                  TextButton(
                    key: const Key('log.clear'),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: entries == null || entries.isEmpty
                        ? null
                        : _clear,
                    child: Text(l10n.logClear),
                  ),
                ],
              ),
            ),
            Expanded(
              child: entries == null
                  ? const SizedBox.shrink()
                  : entries.isEmpty
                  ? Center(
                      child: Text(
                        l10n.logEmpty,
                        style: TextStyle(color: p.textSecondary),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                      itemCount: entries.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final e = entries[i];
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: p.card,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: levelColor(e.level),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      levelLabel(e.level),
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: e.level == LogLevel.error
                                            ? p.card
                                            : p.ink,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${stamp.format(e.timestamp)} · '
                                      '${e.category.name}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: p.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                e.message,
                                style: TextStyle(fontSize: 13, color: p.ink),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
