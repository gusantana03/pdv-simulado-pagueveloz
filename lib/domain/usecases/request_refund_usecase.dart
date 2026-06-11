import '../../core/logger.dart';
import '../entities/order.dart';
import '../enums/order_status.dart';
import '../repositories/order_repository.dart';
import '../../platform/models/refund_result.dart';
import '../../platform/terminal_service.dart';
import 'refund_receipt_builder.dart';

// Caso de uso responsável por solicitar o estorno de um pedido pago.
// Chama o terminal, registra o log e atualiza o pedido no banco se aprovado.
class RequestRefundUseCase {
  final OrderRepository _orders;
  final TerminalService _terminal;

  RequestRefundUseCase(this._orders, this._terminal);

  Future<RefundResult> call(Order order) async {
    final start = DateTime.now();

    final result = await _terminal.requestRefund(
      orderId: order.id,
      amountCents: order.totalCents,
    );

    final latencyMs = DateTime.now().difference(start).inMilliseconds;

    AppLogger.log({
      'event': 'refund_request',
      'orderId': order.id,
      'amountCents': order.totalCents,
      'outcome': result.status.name.toUpperCase(),
      'latencyMs': latencyMs,
    });

    // Só altera o pedido no banco se o estorno for aprovado.
    // Se recusado, o pedido permanece como PAID — o operador pode tentar novamente.
    if (result.status == RefundStatus.approved) {
      final refunded = order.copyWith(
        status: OrderStatus.refunded,
        refundAuthCode: result.refundAuthCode,
        refundedAt: DateTime.now(),
      );
      await _orders.update(refunded);
      await _terminal.printReceipt(refunded.id, buildRefundReceiptLines(refunded));
      return RefundResult(
        status: RefundStatus.approved,
        refundAuthCode: result.refundAuthCode,
        message: result.message,
      );
    }

    return result;
  }
}
