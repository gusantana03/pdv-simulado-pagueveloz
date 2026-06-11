import 'package:equatable/equatable.dart';
import '../enums/sync_status.dart';

// Representa uma tarefa na fila de sincronização.
// Criada sempre que um pagamento retorna TIMEOUT ou o dispositivo está OFFLINE.
// O orderId é a chave de idempotência — retentar com o mesmo orderId
// nunca gera uma cobrança duplicada no terminal.
class SyncTask extends Equatable {
  final String id;
  final String orderId;
  final SyncStatus status;
  final int attempt;           // quantas vezes já tentou reprocessar
  final DateTime lastAttemptAt; // usado para calcular o backoff linear

  const SyncTask({
    required this.id,
    required this.orderId,
    required this.status,
    required this.attempt,
    required this.lastAttemptAt,
  });

  // Cria uma tarefa nova com status PENDING e zero tentativas.
  factory SyncTask.create({required String id, required String orderId}) =>
      SyncTask(
        id: id,
        orderId: orderId,
        status: SyncStatus.pending,
        attempt: 0,
        lastAttemptAt: DateTime.now(),
      );

  // Reconstrói uma SyncTask a partir de uma linha do SQLite.
  factory SyncTask.fromMap(Map<String, dynamic> map) => SyncTask(
        id: map['id'] as String,
        orderId: map['order_id'] as String,
        status: SyncStatus.values.byName(map['status'] as String),
        attempt: map['attempt'] as int,
        lastAttemptAt: DateTime.parse(map['last_attempt_at'] as String),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'order_id': orderId,
        'status': status.name,
        'attempt': attempt,
        'last_attempt_at': lastAttemptAt.toIso8601String(),
      };

  // Cria uma cópia com os campos atualizados após cada tentativa de retry.
  SyncTask copyWith({SyncStatus? status, int? attempt, DateTime? lastAttemptAt}) =>
      SyncTask(
        id: id,
        orderId: orderId,
        status: status ?? this.status,
        attempt: attempt ?? this.attempt,
        lastAttemptAt: lastAttemptAt ?? this.lastAttemptAt,
      );

  @override
  List<Object?> get props => [id, orderId, status, attempt, lastAttemptAt];
}
