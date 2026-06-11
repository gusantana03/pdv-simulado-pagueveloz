import 'package:uuid/uuid.dart';
import '../entities/cart_item.dart';
import '../entities/order.dart';
import '../repositories/order_repository.dart';

// Caso de uso responsável por criar um novo pedido a partir dos itens do carrinho
// e persistí-lo no banco antes de iniciar o pagamento.
class PlaceOrderUseCase {
  final OrderRepository _orders;

  PlaceOrderUseCase(this._orders);

  // O método call() permite chamar a classe como se fosse uma função:
  // await _placeOrder(items: ...) em vez de await _placeOrder.execute(items: ...)
  Future<Order> call({
    required List<CartItem> items,
    int discountCents = 0,
  }) async {
    final order = Order.create(
      id: const Uuid().v4(),
      items: items,
      discountCents: discountCents,
    );

    // Persiste o pedido no SQLite com status PENDING antes de tentar o pagamento.
    // Se o app fechar durante o processamento, o pedido já está salvo e
    // pode ser reprocessado pela fila de sincronização.
    await _orders.save(order);

    return order;
  }
}
