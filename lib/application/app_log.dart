import 'dart:convert';

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/budget_error.dart';
import '../domain/log_entry.dart';
import '../domain/log_export.dart';
import '../domain/log_masking.dart';
import '../domain/log_repository.dart';
import 'providers.dart';

/// Entries kept in the journal; the oldest go first.
const logCapacity = 2000;

/// What may be said about [error] in the journal: a type name and a code,
/// never a message.
String describeError(Object error) => switch (error) {
  PlatformException(:final code) => 'PlatformException $code',
  BudgetError() => budgetErrorName(error),
  _ => error.runtimeType.toString(),
};

/// The application journal. Every message is masked before it is written and
/// a failing write never reaches the caller.
class AppLog implements AppLogger {
  AppLog(this._repository, this._now);

  final LogRepository _repository;
  final DateTime Function() _now;

  Future<void> _write(
    LogLevel level,
    LogCategory category,
    String message,
  ) async {
    try {
      await _repository.append(
        LogEntry(
          timestamp: _now(),
          level: level,
          category: category,
          message: maskSensitive(message),
        ),
        keep: logCapacity,
      );
    } on Object {
      // The journal must never make the app fail.
    }
  }

  @override
  Future<void> info(LogCategory category, String message) =>
      _write(LogLevel.info, category, message);

  @override
  Future<void> warning(LogCategory category, String message) =>
      _write(LogLevel.warning, category, message);

  @override
  Future<void> error(LogCategory category, String message) =>
      _write(LogLevel.error, category, message);

  Future<void> logAppStart() => info(LogCategory.app, 'App started');

  /// Entries, newest first; empty when the journal cannot be read.
  Future<List<LogEntry>> entries() async {
    try {
      return await _repository.entries();
    } on Object {
      return const [];
    }
  }

  Future<void> clear() async {
    try {
      await _repository.clear();
    } on Object {
      // Nothing to report.
    }
  }
}

final appLogProvider = Provider<AppLog>(
  (ref) => AppLog(
    ref.watch(logRepositoryProvider),
    () => ref.read(clockProvider).now(),
  ),
);

/// Saves the whole journal as one text file; false when the user cancelled.
final exportLogProvider = Provider<Future<bool> Function()>(
  (ref) => () async {
    final entries = await ref.read(appLogProvider).entries();
    return ref
        .read(fileGatewayProvider)
        .saveFile(
          suggestedName: logExportFileName(ref.read(clockProvider).now()),
          bytes: utf8.encode(formatLogExport(entries)),
          mimeType: 'text/plain',
        );
  },
);
