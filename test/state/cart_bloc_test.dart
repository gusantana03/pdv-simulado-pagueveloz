import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdv_simulado/domain/entities/cart_item.dart';
import 'package:pdv_simulado/domain/entities/product.dart';
import 'package:pdv_simulado/state/cart/cart_bloc.dart';
import 'package:pdv_simulado/state/cart/cart_event.dart';
import 'package:pdv_simulado/state/cart/cart_state.dart';

void main() {
  const coffee = Product(id: 'p1', name: 'Café', priceCents: 500);
  const sandwich = Product(id: 'p2', name: 'Sanduíche', priceCents: 1200);

  group('CartBloc', () {
    test('initial state is empty CartState', () {
      final bloc = CartBloc();
      expect(bloc.state, const CartState());
      expect(bloc.state.isEmpty, isTrue);
      bloc.close();
    });

    blocTest<CartBloc, CartState>(
      'CartItemAdded adds a new product to the cart',
      build: () => CartBloc(),
      act: (b) => b.add(CartItemAdded(coffee)),
      expect: () => [
        isA<CartState>()
            .having((s) => s.items.length, 'length', 1)
            .having((s) => s.items.first.product, 'product', coffee)
            .having((s) => s.items.first.quantity, 'qty', 1),
      ],
    );

    blocTest<CartBloc, CartState>(
      'CartItemAdded increments quantity for an existing product',
      build: () => CartBloc(),
      act: (b) => b
        ..add(CartItemAdded(coffee))
        ..add(CartItemAdded(coffee)),
      expect: () => [
        isA<CartState>().having((s) => s.items.first.quantity, 'qty', 1),
        isA<CartState>().having((s) => s.items.first.quantity, 'qty', 2),
      ],
    );

    blocTest<CartBloc, CartState>(
      'CartItemAdded with a different product keeps both items',
      build: () => CartBloc(),
      act: (b) => b
        ..add(CartItemAdded(coffee))
        ..add(CartItemAdded(sandwich)),
      expect: () => [
        isA<CartState>().having((s) => s.items.length, 'count', 1),
        isA<CartState>().having((s) => s.items.length, 'count', 2),
      ],
    );

    blocTest<CartBloc, CartState>(
      'CartItemRemoved decrements quantity when qty > 1',
      build: () => CartBloc(),
      seed: () => const CartState(
        items: [CartItem(product: coffee, quantity: 2)],
      ),
      act: (b) => b.add(CartItemRemoved(coffee.id)),
      expect: () => [
        isA<CartState>().having((s) => s.items.first.quantity, 'qty', 1),
      ],
    );

    blocTest<CartBloc, CartState>(
      'CartItemRemoved removes item entirely when qty is 1',
      build: () => CartBloc(),
      seed: () => const CartState(
        items: [CartItem(product: coffee, quantity: 1)],
      ),
      act: (b) => b.add(CartItemRemoved(coffee.id)),
      expect: () => [
        isA<CartState>().having((s) => s.items, 'items', isEmpty),
      ],
    );

    blocTest<CartBloc, CartState>(
      'CartItemRemoved with unknown id emits nothing',
      build: () => CartBloc(),
      act: (b) => b.add(CartItemRemoved('unknown')),
      expect: () => [],
    );

    blocTest<CartBloc, CartState>(
      'CartDiscountApplied sets the discount value',
      build: () => CartBloc(),
      act: (b) => b.add(CartDiscountApplied(150)),
      expect: () => [
        isA<CartState>().having((s) => s.discountCents, 'discount', 150),
      ],
    );

    blocTest<CartBloc, CartState>(
      'CartCleared resets to the initial empty state',
      build: () => CartBloc(),
      seed: () => CartState(
        items: const [CartItem(product: coffee, quantity: 3)],
        discountCents: 50,
      ),
      act: (b) => b.add(CartCleared()),
      expect: () => [const CartState()],
    );

    test('CartState computes subtotal, fee, and total', () {
      const state = CartState(
        items: [
          CartItem(product: coffee, quantity: 2),    // 1000
          CartItem(product: sandwich, quantity: 1),  // 1200
        ],
      );
      expect(state.subtotalCents, 2200);
      expect(state.serviceFeeCents, 220);
      expect(state.totalCents, 2420);
      expect(state.itemCount, 3);
      expect(state.isEmpty, isFalse);
    });

    test('CartState totalCents subtracts the discount', () {
      const state = CartState(
        items: [CartItem(product: coffee, quantity: 2)],
        discountCents: 100,
      );
      expect(state.totalCents, 1000); // 1000 + 100 fee - 100 discount
    });
  });
}
