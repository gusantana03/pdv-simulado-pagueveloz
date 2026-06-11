import 'package:flutter_test/flutter_test.dart';
import 'package:pdv_simulado/data/daos/order_dao.dart';
import 'package:pdv_simulado/data/daos/product_dao.dart';
import 'package:pdv_simulado/domain/entities/cart_item.dart';
import 'package:pdv_simulado/domain/entities/order.dart';
import 'package:pdv_simulado/domain/entities/product.dart';
import 'package:pdv_simulado/domain/enums/order_status.dart';
import 'package:pdv_simulado/domain/enums/payment_method.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../helpers/database_test_helper.dart';

void main() {
  late Database db;
  late OrderDao dao;

  const coffee = Product(id: 'p1', name: 'Café', priceCents: 500);

  setUp(() async {
    db = await openTestDatabase();
    dao = OrderDao(db);

    await ProductDao(db).getAll(); // ensure table exists
    await db.insert('products', coffee.toMap());
  });

  tearDown(() async => db.close());

  Order buildOrder({String id = 'o1', int discount = 0}) => Order.create(
        id: id,
        items: [const CartItem(product: coffee, quantity: 2)],
        discountCents: discount,
      );

  test('insert and retrieve order by id', () async {
    final order = buildOrder();
    await dao.insert(order);

    final loaded = await dao.getById(order.id);
    expect(loaded, isNotNull);
    expect(loaded!.id, order.id);
    expect(loaded.subtotalCents, 1000);
    expect(loaded.totalCents, 1100);
    expect(loaded.items.length, 1);
    expect(loaded.items.first.product.name, 'Café');
  });

  test('getByStatus returns only matching orders', () async {
    await dao.insert(buildOrder(id: 'o1'));
    await dao.insert(buildOrder(id: 'o2'));

    final pending = await dao.getByStatus(OrderStatus.pending);
    expect(pending.length, 2);

    final paid = await dao.getByStatus(OrderStatus.paid);
    expect(paid.length, 0);
  });

  test('update changes order status and authCode', () async {
    final order = buildOrder();
    await dao.insert(order);

    final paid = order.copyWith(
      status: OrderStatus.paid,
      paymentMethod: PaymentMethod.card,
      paymentAuthCode: 'AUTH99',
    );
    await dao.update(paid);

    final loaded = await dao.getById(order.id);
    expect(loaded!.status, OrderStatus.paid);
    expect(loaded.paymentAuthCode, 'AUTH99');
  });

  test('getAll returns all saved orders', () async {
    await dao.insert(buildOrder(id: 'o1'));
    await dao.insert(buildOrder(id: 'o2'));
    await dao.insert(buildOrder(id: 'o3'));

    final all = await dao.getAll();
    expect(all.length, 3);
  });

  test('getById returns null for unknown id', () async {
    final result = await dao.getById('does-not-exist');
    expect(result, isNull);
  });
}
