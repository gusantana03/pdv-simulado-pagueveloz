import '../entities/order.dart';

List<String> buildReceiptLines(Order order) {
  String fmt(int cents) => 'R\$ ${(cents / 100).toStringAsFixed(2)}';

  // toLocal() garante que a data exibida seja no fuso do dispositivo,
  // não em UTC (que é como os timestamps são armazenados no banco).
  final dt = order.createdAt.toLocal();
  final date =
      '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  final time =
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  return [
    'Mini POS - Recibo',
    '$date  $time',
    '-------------------------',
    for (final i in order.items)
      '${i.product.name} x${i.quantity}  ${fmt(i.subtotalCents)}',
    '-------------------------',
    'Subtotal: ${fmt(order.subtotalCents)}',
    'Taxa (10%): ${fmt(order.serviceFeeCents)}',
    if (order.discountCents > 0) 'Desconto: -${fmt(order.discountCents)}',
    'Total: ${fmt(order.totalCents)}',
    'Pagamento: ${order.paymentMethod?.name.toUpperCase() ?? ""}',
    if (order.paymentAuthCode != null) 'Auth: ${order.paymentAuthCode}',
  ];
}
