import 'dart:math' show min;

import 'package:flutter/foundation.dart';
import '../../core/logger.dart';
import '../entities/order.dart';
import '../entities/sync_task.dart';
import '../enums/order_status.dart';
import '../enums/sync_status.dart';
import '../repositories/order_repository.dart';
import '../repositories/sync_task_repository.dart';
import '../../platform/models/card_payment_result.dart';
import '../../platform/models/connectivity_status.dart';
import '../../platform/terminal_service.dart';
import 'receipt_builder.dart';

// Caso de uso responsável por reprocessar os pedidos PENDING na fila de sincronização.
// Chamado pelo SyncBloc tanto no timer automático quanto no botão manual do dashboard.
class ReprocessPendingUseCase {
  static const maxAttempts = 5;
  static const backoffSeconds = 5;

  final OrderRepository _orders;
  final SyncTaskRepository _syncTasks;
  final TerminalService _terminal;

  ReprocessPendingUseCase(this._orders, this._syncTasks, this._terminal);

  Future<List<String>> call({bool forceNow = false}) async {
    debugPrint('[Reprocess] starting — forceNow=$forceNow');

    final connectivity = await _terminal.checkConnectivity();
    debugPrint('[Reprocess] connectivity=$connectivity');
    if (connectivity == ConnectivityStatus.offline) {
      AppLogger.log({'event': 'sync_skip', 'reason': 'OFFLINE'});
      return ['Dispositivo offline — tente novamente mais tarde.'];
    }

    final tasks = await _syncTasks.getPending();
    debugPrint('[Reprocess] pending tasks=${tasks.length}');
    if (tasks.isEmpty) {
      return ['Nenhuma transação pendente na fila.'];
    }

    final outcomes = <String>[];
    for (final task in tasks) {
      debugPrint('[Reprocess] retrying task=${task.id} orderId=${task.orderId} attempt=${task.attempt} status=${task.status}');
      final result = await _retry(task, forceNow: forceNow);
      debugPrint('[Reprocess] result=$result');
      if (result != null) outcomes.add(result);
    }
    return outcomes.isEmpty
        ? ['${tasks.length} tarefa(s) encontrada(s), mas nenhuma pôde ser processada agora.']
        : outcomes;
  }

  Future<String?> _retry(SyncTask task, {bool forceNow = false}) async {
    if (task.attempt >= maxAttempts) {
      await _markFailed(task);
      return 'Pedido ${task.orderId.substring(0, min(8, task.orderId.length)).toUpperCase()}: máx. tentativas atingido → FALHOU';
    }

    // Backoff linear: só retenta após (tentativa × 5 segundos) desde a última tentativa.
    // Ignorado quando o usuário aciona manualmente via dashboard.
    if (!forceNow && task.attempt > 0) {
      final nextAllowedAt = task.lastAttemptAt
          .add(Duration(seconds: task.attempt * backoffSeconds));
      if (DateTime.now().isBefore(nextAllowedAt)) return null;
    }

    final order = await _orders.getById(task.orderId);
    if (order == null) return null;

    // Marca como RETRYING antes de chamar o terminal para que,
    // se o app fechar durante a tentativa, a tarefa não fique presa como PENDING.
    final inProgress = task.copyWith(
      status: SyncStatus.retrying,
      attempt: task.attempt + 1,
      lastAttemptAt: DateTime.now(),
    );
    await _syncTasks.update(inProgress);

    final start = DateTime.now();
    final result = await _terminal.requestCardPayment(
      orderId: order.id,
      amountCents: order.totalCents,
    );
    final latencyMs = DateTime.now().difference(start).inMilliseconds;

    AppLogger.log({
      'event': 'sync_retry',
      'orderId': order.id,
      'syncTaskId': task.id,
      'amountCents': order.totalCents,
      'attempt': inProgress.attempt,
      'outcome': result.status.name.toUpperCase(),
      'latencyMs': latencyMs,
    });

    return await _applyResult(inProgress, order, result);
  }

  Future<String> _applyResult(
    SyncTask task,
    Order order,
    CardPaymentResult result,
  ) async {
    final prefix = 'Pedido ${order.id.substring(0, min(8, order.id.length)).toUpperCase()}';
    switch (result.status) {
      case PaymentStatus.approved:
        final paid = order.copyWith(
          status: OrderStatus.paid,
          paymentAuthCode: result.authCode,
        );
        await _orders.update(paid);
        await _terminal.printReceipt(paid.id, buildReceiptLines(paid));
        await _syncTasks.update(task.copyWith(status: SyncStatus.done));
        return '$prefix: APROVADO (auth: ${result.authCode})';

      case PaymentStatus.declined:
      case PaymentStatus.error:
        await _markFailed(task);
        return '$prefix: RECUSADO';

      case PaymentStatus.timeout:
        return '$prefix: TIMEOUT — será reprocessado';
    }
  }

  Future<void> _markFailed(SyncTask task) async {
    await _syncTasks.update(task.copyWith(status: SyncStatus.failed));
    final order = await _orders.getById(task.orderId);
    if (order != null) {
      await _orders.update(order.copyWith(status: OrderStatus.failed));
    }
  }
}
