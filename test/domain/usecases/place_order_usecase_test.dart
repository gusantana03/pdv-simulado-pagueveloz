import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pdv_simulado/domain/entities/cart_item.dart';
import 'package:pdv_simulado/domain/entities/order.dart';
import 'package:pdv_simulado/domain/entities/product.dart';
import 'package:pdv_simulado/domain/enums/order_status.dart';
import 'package:pdv_simulado/domain/repositories/order_repository.dart';
import 'package:pdv_simulado/domain/usecases/place_order_usecase.dart';

class MockOrderRepository extends Mock implements OrderRepository {}

void main() {
  setUpAll(() {
    registerFallbackValue(Order.create(
      id: 'fallback',
      items: [
        const CartItem(
          product: Product(id: 'fp', name: 'Fallback', priceCents: 100),
          quantity: 1,
        ),
      ],
    ));
  });

  late MockOrderRepository mockOrders;
  late PlaceOrderUseCase useCase;

  const coffee = Product(id: 'p1', name: 'Café', priceCents: 500);

  setUp(() {
    mockOrders = MockOrderRepository();
    useCase = PlaceOrderUseCase(mockOrders);
    when(() => mockOrders.save(any())).thenAnswer((_) async {});
  });

  test('creates order with correct totals and saves it', () async {
    final order = await useCase(
      items: [const CartItem(product: coffee, quantity: 2)],
    );

    expect(order.subtotalCents, 1000);
    expect(order.serviceFeeCents, 100);
    expect(order.totalCents, 1100);
    expect(order.status, OrderStatus.pending);
    verify(() => mockOrders.save(any())).called(1);
  });

  test('applies discount when provided', () async {
    final order = await useCase(
      items: [const CartItem(product: coffee, quantity: 2)],
      discountCents: 100,
    );

    expect(order.discountCents, 100);
    expect(order.totalCents, 1000); // 1100 - 100
  });

  test('generates a unique id for each order', () async {
    final a = await useCase(items: [const CartItem(product: coffee, quantity: 1)]);
    final b = await useCase(items: [const CartItem(product: coffee, quantity: 1)]);

    expect(a.id, isNotEmpty);
    expect(a.id, isNot(equals(b.id)));
  });
}
