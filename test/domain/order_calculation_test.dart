import 'package:flutter_test/flutter_test.dart';
import 'package:pdv_simulado/domain/entities/cart_item.dart';
import 'package:pdv_simulado/domain/entities/order.dart';
import 'package:pdv_simulado/domain/entities/product.dart';
import 'package:pdv_simulado/domain/enums/order_status.dart';

void main() {
  const coffee = Product(id: 'p1', name: 'Café', priceCents: 500);
  const sandwich = Product(id: 'p2', name: 'Sanduíche', priceCents: 1200);

  group('Order.create — total calculation', () {
    test('single item: subtotal, 10% fee, total', () {
      final order = Order.create(
        id: 'o1',
        items: [const CartItem(product: coffee, quantity: 2)],
      );

      expect(order.subtotalCents, 1000);
      expect(order.serviceFeeCents, 100);
      expect(order.discountCents, 0);
      expect(order.totalCents, 1100);
    });

    test('multiple items: correct subtotal', () {
      final order = Order.create(
        id: 'o2',
        items: [
          const CartItem(product: coffee, quantity: 1),
          const CartItem(product: sandwich, quantity: 2),
        ],
      );

      expect(order.subtotalCents, 2900);
      expect(order.serviceFeeCents, 290);
      expect(order.totalCents, 3190);
    });

    test('fee rounds correctly for non-round values', () {
      const odd = Product(id: 'p3', name: 'Item', priceCents: 333);
      final order = Order.create(
        id: 'o3',
        items: [const CartItem(product: odd, quantity: 1)],
      );

      // 333 × 10% = 33.3 → rounds to 33
      expect(order.serviceFeeCents, 33);
      expect(order.totalCents, 366);
    });

    test('discount is subtracted from total', () {
      final order = Order.create(
        id: 'o4',
        items: [const CartItem(product: coffee, quantity: 2)],
        discountCents: 200,
      );

      expect(order.subtotalCents, 1000);
      expect(order.serviceFeeCents, 100);
      expect(order.discountCents, 200);
      expect(order.totalCents, 900);
    });

    test('new order starts as PENDING', () {
      final order = Order.create(
        id: 'o5',
        items: [const CartItem(product: coffee, quantity: 1)],
      );

      expect(order.status, OrderStatus.pending);
      expect(order.paymentMethod, isNull);
      expect(order.paymentAuthCode, isNull);
    });
  });

  group('CartItem', () {
    test('subtotalCents = priceCents × quantity', () {
      const item = CartItem(product: coffee, quantity: 3);
      expect(item.subtotalCents, 1500);
    });
  });

  group('Order.copyWith — status transitions', () {
    late Order baseOrder;

    setUp(() {
      baseOrder = Order.create(
        id: 'o6',
        items: [const CartItem(product: coffee, quantity: 1)],
      );
    });

    test('PENDING → PAID', () {
      final paid = baseOrder.copyWith(
        status: OrderStatus.paid,
        paymentAuthCode: 'ABC123',
      );
      expect(paid.status, OrderStatus.paid);
      expect(paid.paymentAuthCode, 'ABC123');
    });

    test('PENDING → FAILED', () {
      final failed = baseOrder.copyWith(status: OrderStatus.failed);
      expect(failed.status, OrderStatus.failed);
    });

    test('PENDING → PENDING (stays)', () {
      final pending = baseOrder.copyWith(status: OrderStatus.pending);
      expect(pending.status, OrderStatus.pending);
    });
  });
}
