import '../entities/sync_task.dart';

// Contrato que define as operações disponíveis sobre tarefas de sincronização.
// O SyncBloc depende apenas desta interface para enfileirar e atualizar tarefas —
// sem conhecer nada sobre SQLite ou como os dados são persistidos.
abstract class SyncTaskRepository {
  Future<void> save(SyncTask task);
  Future<SyncTask?> getById(String id);
  Future<List<SyncTask>> getPending();
  Future<void> update(SyncTask task);
}
