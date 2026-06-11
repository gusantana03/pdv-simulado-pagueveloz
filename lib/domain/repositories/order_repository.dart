import '../entities/order.dart';
import '../enums/order_status.dart';

// Contrato que define as operações disponíveis sobre pedidos.
// BLoCs e casos de uso dependem apenas desta interface —
// nunca da implementação concreta SqliteOrderRepository.
// Isso permite trocar o banco de dados sem alterar a lógica da aplicação.
abstract class OrderRepository {
  Future<void> save(Order order);
  Future<Order?> getById(String id);
  Future<List<Order>> getAll();
  Future<List<Order>> getByStatus(OrderStatus status);
  Future<void> update(Order order);
}
