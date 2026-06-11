import 'package:flutter/services.dart';
import 'models/card_payment_result.dart';
import 'models/connectivity_status.dart';
import 'models/refund_result.dart';

// Contrato da ponte entre Dart e Java. Definido como abstract class para
// permitir substituição por uma implementação fake nos testes.
abstract class TerminalService {
  Future<ConnectivityStatus> checkConnectivity();

  Future<CardPaymentResult> requestCardPayment({
    required String orderId,
    required int amountCents,
    int timeoutMs = 15000,
    String? forceOutcome,
  });

  Future<bool> printReceipt(String orderId, List<String> lines);

  Future<RefundResult> requestRefund({
    required String orderId,
    required int amountCents,
  });
}

class TerminalServiceImpl implements TerminalService {
  static const _channel = MethodChannel('com.company.smartpos/terminal');

  @override
  Future<ConnectivityStatus> checkConnectivity() async {
    final res = await _channel.invokeMethod<Map>('checkConnectivity');
    return res?['network'] == 'ONLINE'
        ? ConnectivityStatus.online
        : ConnectivityStatus.offline;
  }

  // O Dart fica pausado no await até o Java chamar result.success().
  // Em caso de TIMEOUT, essa espera pode durar até timeoutMs milissegundos.
  @override
  Future<CardPaymentResult> requestCardPayment({
    required String orderId,
    required int amountCents,
    int timeoutMs = 15000,
    String? forceOutcome,
  }) async {
    final res = await _channel.invokeMethod<Map>('requestCardPayment', {
      'orderId': orderId,
      'amountCents': amountCents,
      'timeoutMs': timeoutMs,
      'forceOutcome': forceOutcome,
    });

    final status = _parseStatus(res?['status'] as String? ?? 'ERROR');
    return CardPaymentResult(
      status: status,
      authCode: res?['authCode'] as String?,
      message: res?['message'] as String?,
    );
  }

  @override
  Future<bool> printReceipt(String orderId, List<String> lines) async {
    final res = await _channel.invokeMethod<Map>('printReceipt', {
      'orderId': orderId,
      'lines': lines,
    });
    return res?['status'] == 'OK';
  }

  // Envia a solicitação de estorno ao Java e aguarda o resultado.
  // O delay de 2,5s vem do RefundService.java, não do Dart.
  @override
  Future<RefundResult> requestRefund({
    required String orderId,
    required int amountCents,
  }) async {
    final res = await _channel.invokeMethod<Map>('requestRefund', {
      'orderId': orderId,
      'amountCents': amountCents,
    });
    final status = _parseRefundStatus(res?['status'] as String? ?? 'ERROR');
    return RefundResult(
      status: status,
      refundAuthCode: res?['refundAuthCode'] as String?,
      message: res?['message'] as String?,
    );
  }

  RefundStatus _parseRefundStatus(String raw) {
    switch (raw) {
      case 'APPROVED':
        return RefundStatus.approved;
      case 'DECLINED':
        return RefundStatus.declined;
      default:
        return RefundStatus.error;
    }
  }

  PaymentStatus _parseStatus(String raw) {
    switch (raw) {
      case 'APPROVED':
        return PaymentStatus.approved;
      case 'DECLINED':
        return PaymentStatus.declined;
      case 'TIMEOUT':
        return PaymentStatus.timeout;
      default:
        return PaymentStatus.error;
    }
  }
}
