import 'package:budget/application/app_log.dart';
import 'package:budget/domain/log_entry.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The journal of [container], newest first.
Future<List<LogEntry>> journal(ProviderContainer container) =>
    container.read(appLogProvider).entries();

/// Every message of the journal, one per line.
Future<String> journalText(ProviderContainer container) async =>
    (await journal(container)).map((e) => e.message).join('\n');
