import 'dart:io';

import 'package:budget/application/backup.dart';
import 'package:budget/application/categories.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/domain/backup/backup_codec.dart';
import 'package:budget/domain/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

/// Stand-in for the secure storage (bank application id, session tokens).
const _secrets = {
  'enable_banking.application_id': 'SECRET-APP-ID-7731',
  'enable_banking.session': 'SECRET-SESSION-TOKEN-9482',
  'keystore.alias': 'SECRET-KEY-ALIAS-5516',
};

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() async {
    db = await demoDatabase();
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        // UTC so the expected `exportedAt` does not depend on the machine zone.
        clockProvider.overrideWithValue(
          FixedClock(DateTime.utc(2026, 11, 27, 10)),
        ),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<String> export() async => BackupCodec.encode(
    await exportBackup(container.read(useCaseRefProvider)),
  );

  test('the export of DemoData is byte for byte the v1 contract', () async {
    // The contract, except the version of the app that writes the file.
    final expected = File('test/fixtures/backup/v1.json')
        .readAsStringSync()
        .replaceFirst('"app": "0.1.0"', '"app": "$appVersion"');

    expect(await export(), expected);
  });

  test('the JSON is indented, amounts in cents, dates as YYYY-MM-DD', () async {
    final json = await export();

    expect(
      json,
      contains('\n  "accounts": [\n    {\n      "id": "acc-current"'),
    );
    expect(json, contains('"openingBalanceCents": 154229'));
    expect(json, contains('"amountCents": -24605'));
    expect(json, contains('"date": "2026-11-05"'));
    expect(json, contains('"kind": "savings"'));
    expect(json, contains('"source": "matched"'));
    expect(json, isNot(contains('.0,')));
  });

  test('no key or value of the secure storage reaches the file', () async {
    final json = await export();

    for (final entry in _secrets.entries) {
      expect(json, isNot(contains(entry.key)));
      expect(json, isNot(contains(entry.value)));
    }
  });
}
