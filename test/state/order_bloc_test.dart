import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pdv_simulado/domain/entities/cart_item.dart';
import 'package:pdv_simulado/domain/entities/order.dart';
import 'package:pdv_simulado/domain/entities/product.dart';
import 'package:pdv_simulado/domain/enums/order_status.dart';
import 'package:pdv_simulado/domain/usecases/place_order_usecase.dart';
import 'package:pdv_simulado/domain/usecases/process_payment_usecase.dart';
import 'package:pdv_simulado/state/order/order_bloc.dart';
import 'package:pdv_simulado/state/order/order_event.dart';
import 'package:pdv_simulado/state/order/order_state.dart';

class MockPlaceOrderUseCase extends Mock implements PlaceOrderUseCase {}
class MockProcessPaymentUseCase extends Mock implements ProcessPaymentUseCase {}

void main() {
  late MockPlaceOrderUseCase mockPlaceOrder;
  late MockProcessPaymentUseCase mockProcessPayment;

  const product = Product(id: 'p1', name: 'Café', priceCents: 500);
  final items = [const CartItem(product: product, quantity: 1)];
  final draft = Order.create(id: 'o1', items: items);

  setUp(() {
    mockPlaceOrder = MockPlaceOrderUseCase();
    mockProcessPayment = MockProcessPaymentUseCase();
    registerFallbackValue(draft);
    registerFallbackValue(items);
  });

  OrderBloc build() => OrderBloc(mockPlaceOrder, mockProcessPayment);

  void stubPlaceOrder() {
    when(() => mockPlaceOrder(
      items: any(named: 'items'),
      discountCents: any(named: 'discountCents'),
    )).thenAnswer((_) async => draft);
  }

  group('OrderBloc', () {
    test('initial state is OrderInitial', () {
      expect(build().state, isA<OrderInitial>());
    });

    blocTest<OrderBloc, OrderState>(
      'APPROVED → OrderProcessing then OrderPaid',
      build: () {
        stubPlaceOrder();
        when(() => mockProcessPayment(
          any(),
          forceOutcome: any(named: 'forceOutcome'),
        )).thenAnswer((_) async =>
            draft.copyWith(status: OrderStatus.paid, paymentAuthCode: 'AUTH1'));
        return build();
      },
      act: (b) => b.add(OrderPaymentRequested(items: items, forceOutcome: 'APPROVED')),
      expect: () => [isA<OrderProcessing>(), isA<OrderPaid>()],
      verify: (b) => expect((b.state as OrderPaid).order.status, OrderStatus.paid),
    );

    blocTest<OrderBloc, OrderState>(
      'DECLINED → OrderProcessing then OrderDeclined',
      build: () {
        stubPlaceOrder();
        when(() => mockProcessPayment(
          any(),
          forceOutcome: any(named: 'forceOutcome'),
        )).thenAnswer((_) async => draft.copyWith(status: OrderStatus.failed));
        return build();
      },
      act: (b) => b.add(OrderPaymentRequested(items: items, forceOutcome: 'DECLINED')),
      expect: () => [isA<OrderProcessing>(), isA<OrderDeclined>()],
    );

    blocTest<OrderBloc, OrderState>(
      'TIMEOUT → OrderProcessing then OrderPending',
      build: () {
        stubPlaceOrder();
        when(() => mockProcessPayment(
          any(),
          forceOutcome: any(named: 'forceOutcome'),
        )).thenAnswer((_) async => draft.copyWith(status: OrderStatus.pending));
        return build();
      },
      act: (b) => b.add(OrderPaymentRequested(items: items, forceOutcome: 'TIMEOUT')),
      expect: () => [isA<OrderProcessing>(), isA<OrderPending>()],
    );

    blocTest<OrderBloc, OrderState>(
      'unexpected order status hits default branch → OrderError',
      build: () {
        stubPlaceOrder();
        // processPayment retorna pedido com status refunded — não tratado no switch
        when(() => mockProcessPayment(
          any(),
          forceOutcome: any(named: 'forceOutcome'),
        )).thenAnswer((_) async => draft.copyWith(status: OrderStatus.refunded));
        return build();
      },
      act: (b) => b.add(OrderPaymentRequested(items: items)),
      expect: () => [isA<OrderProcessing>(), isA<OrderError>()],
    );

    blocTest<OrderBloc, OrderState>(
      'exception in placeOrder → OrderProcessing then OrderError',
      build: () {
        when(() => mockPlaceOrder(
          items: any(named: 'items'),
          discountCents: any(named: 'discountCents'),
        )).thenThrow(Exception('db failure'));
        return build();
      },
      act: (b) => b.add(OrderPaymentRequested(items: items)),
      expect: () => [isA<OrderProcessing>(), isA<OrderError>()],
    );
  });
}
