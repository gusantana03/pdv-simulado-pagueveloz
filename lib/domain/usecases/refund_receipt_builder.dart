import '../entities/order.dart';

List<String> buildRefundReceiptLines(Order order) {
  String fmt(int cents) => 'R\$ ${(cents / 100).toStringAsFixed(2)}';

  final dt = (order.refundedAt ?? DateTime.now()).toLocal();
  final date =
      '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  final time =
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  return [
    'Mini POS - Comprovante de Estorno',
    '$date  $time',
    '-------------------------',
    'Pedido: ${order.id.substring(0, 8).toUpperCase()}',
    '-------------------------',
    for (final i in order.items)
      '${i.product.name} x${i.quantity}  ${fmt(i.subtotalCents)}',
    '-------------------------',
    'Total estornado: ${fmt(order.totalCents)}',
    'Auth pagamento: ${order.paymentAuthCode ?? "-"}',
    'Auth estorno:   ${order.refundAuthCode ?? "-"}',
  ];
}
