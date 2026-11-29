import 'dart:convert';

import 'package:budget/application/backup.dart';
import 'package:budget/application/categories.dart' show useCaseRefProvider;
import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/repositories/drift_scheduled_payment_repository.dart';
import 'package:budget/domain/backup/backup_codec.dart';
import 'package:budget/domain/clock.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/backup_fixtures.dart';
import '../helpers/pump_app.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  ProviderContainer containerOn(AppDatabase database) {
    final c = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(database),
        clockProvider.overrideWithValue(
          FixedClock(DateTime.utc(2026, 11, 27, 10)),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<String> export(ProviderContainer c) async =>
      BackupCodec.encode(await exportBackup(c.read(useCaseRefProvider)));

  Future<void> restore(ProviderContainer c, String json) =>
      restoreBackup(c.read(useCaseRefProvider), BackupCodec.decode(json));

  Future<AppDatabase> emptyDatabase() async {
    final empty = AppDatabase(NativeDatabase.memory());
    addTearDown(empty.close);
    return empty;
  }

  test('the export writes active: a paused Assurance auto is false, Salaire '
      'true, and the format version stays 1', () async {
    final db = await demoDatabase();
    addTearDown(db.close);
    final repo = DriftScheduledPaymentRepository(db);
    final insurance = (await repo.getAll()).firstWhere((p) => p.id == 'sp-01');
    await repo.upsert(insurance.copyWith(active: false));

    final json =
        jsonDecode(await export(containerOn(db))) as Map<String, dynamic>;

    expect(json['version'], 1);
    final byId = {
      for (final p in json['scheduledPayments'] as List<dynamic>)
        (p as Map<String, dynamic>)['id']: p['active'],
    };
    expect(byId['sp-01'], false);
    expect(byId['sp-02'], true);
  });

  test('export then restore on an empty database keeps a paused payment '
      'paused', () async {
    final db = await demoDatabase();
    addTearDown(db.close);
    final repo = DriftScheduledPaymentRepository(db);
    final insurance = (await repo.getAll()).firstWhere((p) => p.id == 'sp-01');
    await repo.upsert(insurance.copyWith(active: false));
    final exported = await export(containerOn(db));
    final empty = await emptyDatabase();
    final other = containerOn(empty);

    await restore(other, exported);

    final restored = await DriftScheduledPaymentRepository(empty).getAll();
    expect(restored.firstWhere((p) => p.id == 'sp-01').active, isFalse);
    expect(
      restored.where((p) => p.id != 'sp-01').every((p) => p.active),
      isTrue,
    );
    expect(await export(other), exported);
  });

  test('a backup without the active field restores active payments', () async {
    final legacy = editedBackupJson((j) {
      for (final p in j['scheduledPayments'] as List<dynamic>) {
        (p as Map<String, dynamic>).remove('active');
      }
    });
    final empty = await emptyDatabase();

    await restore(containerOn(empty), legacy);

    final restored = await DriftScheduledPaymentRepository(empty).getAll();
    expect(restored, hasLength(12));
    expect(restored.every((p) => p.active), isTrue);
  });
}
