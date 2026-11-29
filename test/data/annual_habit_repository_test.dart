import 'package:budget/data/db/database.dart';
import 'package:budget/data/repositories/drift_annual_habit_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DriftAnnualHabitRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftAnnualHabitRepository(db);
  });

  tearDown(() => db.close());

  test(
    'a habit without a row is enabled: neither disabled nor deleted',
    () async {
      expect(await repo.disabled(), isEmpty);
      expect(await repo.deleted(), isEmpty);
    },
  );

  test('setEnabled(false) disables, setEnabled(true) enables again', () async {
    await repo.setEnabled('cat:cat-misc@11', enabled: false);
    expect(await repo.disabled(), {'cat:cat-misc@11'});
    expect(await repo.deleted(), isEmpty);

    await repo.setEnabled('cat:cat-misc@11', enabled: true);
    expect(await repo.disabled(), isEmpty);
    expect(await repo.deleted(), isEmpty);
  });

  test('delete moves an enabled habit to deleted, not to disabled', () async {
    await repo.delete('cat:cat-misc@11');

    expect(await repo.deleted(), {'cat:cat-misc@11'});
    expect(await repo.disabled(), isEmpty);
  });

  test('delete also works on a disabled habit', () async {
    await repo.setEnabled('cat:cat-misc@11', enabled: false);
    await repo.delete('cat:cat-misc@11');

    expect(await repo.deleted(), {'cat:cat-misc@11'});
    expect(await repo.disabled(), isEmpty);
  });

  test('restore brings a deleted habit back enabled', () async {
    await repo.setEnabled('cat:cat-misc@11', enabled: false);
    await repo.delete('cat:cat-misc@11');
    await repo.restore('cat:cat-misc@11');

    expect(await repo.deleted(), isEmpty);
    expect(await repo.disabled(), isEmpty);
  });

  test('watchDeleted emits the deleted keys as they change', () async {
    final emitted = <Set<String>>[];
    final sub = repo.watchDeleted().listen(emitted.add);
    addTearDown(sub.cancel);
    await pumpEventQueue();
    await repo.delete('cat:cat-misc@11');
    await pumpEventQueue();
    await repo.restore('cat:cat-misc@11');
    await pumpEventQueue();

    expect(emitted.first, isEmpty);
    expect(emitted, contains(equals({'cat:cat-misc@11'})));
    expect(emitted.last, isEmpty);
  });

  test('watchDisabled does not list a deleted habit', () async {
    await repo.setEnabled('cat:cat-misc@11', enabled: false);
    await repo.delete('cat:cat-misc@11');

    expect(await repo.watchDisabled().first, isEmpty);
  });
}
