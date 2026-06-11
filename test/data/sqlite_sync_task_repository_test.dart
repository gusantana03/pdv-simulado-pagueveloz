import 'package:flutter_test/flutter_test.dart';
import 'package:pdv_simulado/data/daos/sync_task_dao.dart';
import 'package:pdv_simulado/domain/entities/sync_task.dart';
import 'package:pdv_simulado/domain/enums/sync_status.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../helpers/database_test_helper.dart';

void main() {
  late Database db;
  late SyncTaskDao dao;

  setUp(() async {
    db = await openTestDatabase();
    dao = SyncTaskDao(db);
  });

  tearDown(() async => db.close());

  SyncTask buildTask({String id = 't1', String orderId = 'o1'}) =>
      SyncTask.create(id: id, orderId: orderId);

  test('insert and retrieve by id', () async {
    final task = buildTask();
    await dao.insert(task);

    final loaded = await dao.getById(task.id);
    expect(loaded, isNotNull);
    expect(loaded!.orderId, 'o1');
    expect(loaded.status, SyncStatus.pending);
    expect(loaded.attempt, 0);
  });

  test('getPending returns only pending and retrying tasks', () async {
    await dao.insert(buildTask(id: 't1'));
    await dao.insert(buildTask(id: 't2'));

    final doneTask = SyncTask(
      id: 't3',
      orderId: 'o3',
      status: SyncStatus.done,
      attempt: 1,
      lastAttemptAt: DateTime.now(),
    );
    await dao.insert(doneTask);

    final pending = await dao.getPending();
    expect(pending.length, 2);
    expect(pending.every((t) =>
        t.status == SyncStatus.pending || t.status == SyncStatus.retrying), isTrue);
  });

  test('update changes status and attempt count', () async {
    final task = buildTask();
    await dao.insert(task);

    final updated = task.copyWith(
      status: SyncStatus.retrying,
      attempt: 1,
      lastAttemptAt: DateTime.now(),
    );
    await dao.update(updated);

    final loaded = await dao.getById(task.id);
    expect(loaded!.status, SyncStatus.retrying);
    expect(loaded.attempt, 1);
  });

  test('PENDING → DONE transition', () async {
    final task = buildTask();
    await dao.insert(task);

    await dao.update(task.copyWith(status: SyncStatus.done));

    final pending = await dao.getPending();
    expect(pending, isEmpty);
  });

  test('getById returns null for unknown id', () async {
    final result = await dao.getById('no-such-task');
    expect(result, isNull);
  });
}
