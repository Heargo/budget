import 'package:budget/application/app_log.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/log_entry.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/log_helpers.dart';

final _now = DateTime(2026, 11, 27, 10);

({ProviderContainer container, AppDatabase db}) _setUp() {
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(db),
      clockProvider.overrideWithValue(FixedClock(_now)),
    ],
  );
  addTearDown(container.dispose);
  return (container: container, db: db);
}

void main() {
  test(
    'an entry keeps its level, category, message and the clock time',
    () async {
      final s = _setUp();

      await s.container
          .read(appLogProvider)
          .warning(LogCategory.http, 'GET /sessions 429');

      final entries = await journal(s.container);
      expect(entries, hasLength(1));
      expect(entries.single.level, LogLevel.warning);
      expect(entries.single.category, LogCategory.http);
      expect(entries.single.message, 'GET /sessions 429');
      expect(entries.single.timestamp, _now);
    },
  );

  test('entries come back newest first', () async {
    final s = _setUp();
    final log = s.container.read(appLogProvider);

    await log.info(LogCategory.app, 'first');
    await log.error(LogCategory.sync, 'second');
    await log.info(LogCategory.ui, 'third');

    expect((await journal(s.container)).map((e) => e.message).toList(), [
      'third',
      'second',
      'first',
    ]);
  });

  test('a message is masked before it is written', () async {
    final s = _setUp();

    await s.container
        .read(appLogProvider)
        .error(
          LogCategory.bank,
          'Failed Bearer abc.def for FR7630006000011234567890189 '
          'session aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee ?code=abc123&state=zzz',
        );

    final message = (await journal(s.container)).single.message;
    expect(message, isNot(contains('abc.def')));
    expect(message, isNot(contains('FR76')));
    expect(message, isNot(contains('aaaaaaaa')));
    expect(message, isNot(contains('abc123')));
    expect(message, startsWith('Failed '));
  });

  test('beyond 2000 entries the oldest are deleted', () async {
    final s = _setUp();
    final log = s.container.read(appLogProvider);

    for (var i = 0; i < 2005; i++) {
      await log.info(LogCategory.app, 'entry $i');
    }

    final entries = await journal(s.container);
    expect(entries, hasLength(2000));
    expect(entries.first.message, 'entry 2004');
    expect(entries.last.message, 'entry 5');
  });

  test('clear empties the journal', () async {
    final s = _setUp();
    final log = s.container.read(appLogProvider);
    await log.info(LogCategory.app, 'one');
    await log.info(LogCategory.app, 'two');

    await log.clear();

    expect(await journal(s.container), isEmpty);
  });

  test('a write that fails does not throw', () async {
    final s = _setUp();
    final log = s.container.read(appLogProvider);
    await s.db.close();

    await expectLater(
      log.error(LogCategory.app, 'database is gone'),
      completes,
    );
  });
}
