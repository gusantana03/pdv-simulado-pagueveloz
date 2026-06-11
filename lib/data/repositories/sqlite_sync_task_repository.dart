import '../../domain/entities/sync_task.dart';
import '../../domain/repositories/sync_task_repository.dart';
import '../daos/sync_task_dao.dart';
import '../database/database_helper.dart';

// Implementação concreta do SyncTaskRepository usando SQLite.
// Faz a ponte entre o contrato definido no domínio e o SyncTaskDao.
class SqliteSyncTaskRepository implements SyncTaskRepository {
  final DatabaseHelper _helper;
  SqliteSyncTaskRepository(this._helper);

  // Getter que obtém a conexão do banco e cria o DAO a cada chamada.
  // O DatabaseHelper sempre retorna a mesma conexão já aberta.
  Future<SyncTaskDao> get _dao async =>
      SyncTaskDao(await _helper.database);

  @override
  Future<void> save(SyncTask task) async => (await _dao).insert(task);

  @override
  Future<SyncTask?> getById(String id) async => (await _dao).getById(id);

  @override
  Future<List<SyncTask>> getPending() async => (await _dao).getPending();

  @override
  Future<void> update(SyncTask task) async => (await _dao).update(task);
}
