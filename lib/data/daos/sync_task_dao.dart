import 'package:sqflite/sqflite.dart';
import '../../domain/entities/sync_task.dart';
import '../../domain/enums/sync_status.dart';

class SyncTaskDao {
  final Database db;
  SyncTaskDao(this.db);

  // Insere ou substitui uma tarefa na fila.
  // ConflictAlgorithm.replace garante idempotência: criar a mesma tarefa
  // duas vezes (mesmo id) apenas sobrescreve, sem gerar duplicata.
  Future<void> insert(SyncTask task) async {
    await db.insert('sync_tasks', task.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<SyncTask?> getById(String id) async {
    final rows =
        await db.query('sync_tasks', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return SyncTask.fromMap(rows.first);
  }

  Future<List<SyncTask>> getPending() async {
    final rows = await db.query(
      'sync_tasks',
      where: 'status = ? OR status = ?',
      whereArgs: [SyncStatus.pending.name, SyncStatus.retrying.name],
    );
    return rows.map(SyncTask.fromMap).toList();
  }

  Future<void> update(SyncTask task) async {
    await db.update('sync_tasks', task.toMap(),
        where: 'id = ?', whereArgs: [task.id]);
  }
}
