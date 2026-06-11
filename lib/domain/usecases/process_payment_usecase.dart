import 'package:uuid/uuid.dart';
import '../../core/logger.dart';
import '../entities/order.dart';
import '../entities/sync_task.dart';
import '../enums/order_status.dart';
import '../enums/payment_method.dart';
import '../repositories/order_repository.dart';
import '../repositories/sync_task_repository.dart';
import '../../platform/models/card_payment_result.dart';
import '../../platform/terminal_service.dart';
import 'receipt_builder.dart';

// Caso de uso responsável por enviar o pagamento ao terminal Java,
// aguardar o resultado e atualizar o pedido no banco conforme o desfecho.
class ProcessPaymentUseCase {
  final OrderRepository _orders;
  final SyncTaskRepository _syncTasks;
  final TerminalService _terminal;

  ProcessPaymentUseCase(this._orders, this._syncTasks, this._terminal);

  Future<Order> call(Order order, {String? forceOutcome}) async {
    final start = DateTime.now();

    // Envia o pagamento ao Java via Platform Channel e aguarda o resultado.
    // Esta chamada pode levar até 15 segundos em caso de TIMEOUT.
    final result = await _terminal.requestCardPayment(
      orderId: order.id,
      amountCents: order.totalCents,
      forceOutcome: forceOutcome,
    );

    final latencyMs = DateTime.now().difference(start).inMilliseconds;
    AppLogger.log({
      'event': 'payment_request',
      'orderId': order.id,
      'amountCents': order.totalCents,
      'attempt': 1,
      'outcome': result.status.name.toUpperCase(),
      'latencyMs': latencyMs,
    });

    final updated = await _applyResult(order, result);
    return updated;
  }

  Future<Order> _applyResult(Order order, CardPaymentResult result) async {
    switch (result.status) {
      case PaymentStatus.approved:
        final paid = order.copyWith(
          status: OrderStatus.paid,
          paymentMethod: PaymentMethod.card,
          paymentAuthCode: result.authCode,
        );
        await _orders.update(paid);
        await _terminal.printReceipt(paid.id, buildReceiptLines(paid));
        return paid;

      // DECLINED não cria SyncTask — não há motivo para reprocessar uma recusa.
      case PaymentStatus.declined:
        final failed = order.copyWith(
          status: OrderStatus.failed,
          paymentMethod: PaymentMethod.card,
        );
        await _orders.update(failed);
        return failed;

      // TIMEOUT/ERROR: terminal não confirmou — salva como PENDING e cria SyncTask
      // para reprocessar quando a conexão voltar.
      case PaymentStatus.timeout:
      case PaymentStatus.error:
        final pending = order.copyWith(
          status: OrderStatus.pending,
          paymentMethod: PaymentMethod.card,
        );
        await _orders.update(pending);
        final task = SyncTask.create(
          id: const Uuid().v4(),
          orderId: order.id,
        );
        await _syncTasks.save(task);
        return pending;
    }
  }
}
