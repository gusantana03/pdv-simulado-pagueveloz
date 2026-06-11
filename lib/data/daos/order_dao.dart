import 'package:sqflite/sqflite.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/product.dart';
import '../../domain/enums/order_status.dart';

class OrderDao {
  final Database db;
  OrderDao(this.db);

  // Insere o pedido e seus itens dentro de uma transação.
  // Transação garante que as duas operações acontecem juntas —
  // se uma falhar, o banco desfaz tudo e nenhum dado fica pela metade.
  Future<void> insert(Order order) async {
    await db.transaction((txn) async {
      await txn.insert('orders', order.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);
      await _insertCartItems(txn, order);
    });
  }

  // Atualiza o pedido e recria seus itens dentro de uma transação.
  // Os itens antigos são deletados antes de inserir os novos para
  // evitar duplicatas ao reprocessar um pedido.
  Future<void> update(Order order) async {
    await db.transaction((txn) async {
      await txn.update('orders', order.toMap(),
          where: 'id = ?', whereArgs: [order.id]);
      await txn.delete('cart_items',
          where: 'order_id = ?', whereArgs: [order.id]);
      await _insertCartItems(txn, order);
    });
  }

  Future<Order?> getById(String id) async {
    final rows = await db.query('orders', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    final items = await _loadCartItems(id);
    return Order.fromMap(rows.first, items);
  }

  Future<List<Order>> getAll() async {
    final rows = await db.query('orders', orderBy: 'created_at DESC');
    return _hydrateOrders(rows);
  }

  Future<List<Order>> getByStatus(OrderStatus status) async {
    final rows = await db.query('orders',
        where: 'status = ?',
        whereArgs: [status.name],
        orderBy: 'created_at DESC');
    return _hydrateOrders(rows);
  }

  Future<void> _insertCartItems(DatabaseExecutor txn, Order order) async {
    for (final item in order.items) {
      await txn.insert('cart_items', {
        'order_id': order.id,
        'product_id': item.product.id,
        'quantity': item.quantity,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  // Busca os itens de um pedido fazendo JOIN entre cart_items e products.
  // O JOIN é necessário porque cart_items só guarda o product_id —
  // os dados completos do produto estão na tabela products.
  Future<List<CartItem>> _loadCartItems(String orderId) async {
    final rows = await db.rawQuery('''
      SELECT p.id, p.name, p.price_cents, ci.quantity
      FROM cart_items ci
      INNER JOIN products p ON ci.product_id = p.id
      WHERE ci.order_id = ?
    ''', [orderId]);

    return rows.map((row) {
      final product = Product.fromMap(row);
      return CartItem(product: product, quantity: row['quantity'] as int);
    }).toList();
  }

  // Carrega os itens de cada pedido e monta a lista completa de Orders.
  // Chamado após qualquer query que retorne múltiplos pedidos.
  Future<List<Order>> _hydrateOrders(List<Map<String, dynamic>> rows) async {
    final orders = <Order>[];
    for (final row in rows) {
      final items = await _loadCartItems(row['id'] as String);
      orders.add(Order.fromMap(row, items));
    }
    return orders;
  }
}
