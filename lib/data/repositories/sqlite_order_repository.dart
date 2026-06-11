import '../../domain/entities/order.dart';
import '../../domain/enums/order_status.dart';
import '../../domain/repositories/order_repository.dart';
import '../daos/order_dao.dart';
import '../database/database_helper.dart';

// Implementação concreta do OrderRepository usando SQLite.
// Faz a ponte entre o contrato definido no domínio e o OrderDao.
class SqliteOrderRepository implements OrderRepository {
  final DatabaseHelper _helper;
  SqliteOrderRepository(this._helper);

  // Getter que obtém a conexão do banco e cria o DAO a cada chamada.
  // O DatabaseHelper sempre retorna a mesma conexão já aberta.
  Future<OrderDao> get _dao async => OrderDao(await _helper.database);

  @override
  Future<void> save(Order order) async => (await _dao).insert(order);

  @override
  Future<Order?> getById(String id) async => (await _dao).getById(id);

  @override
  Future<List<Order>> getAll() async => (await _dao).getAll();

  @override
  Future<List<Order>> getByStatus(OrderStatus status) async =>
      (await _dao).getByStatus(status);

  @override
  Future<void> update(Order order) async => (await _dao).update(order);
}
