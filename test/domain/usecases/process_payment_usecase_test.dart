import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pdv_simulado/domain/entities/cart_item.dart';
import 'package:pdv_simulado/domain/entities/order.dart';
import 'package:pdv_simulado/domain/entities/product.dart';
import 'package:pdv_simulado/domain/entities/sync_task.dart';
import 'package:pdv_simulado/domain/enums/order_status.dart';
import 'package:pdv_simulado/domain/repositories/order_repository.dart';
import 'package:pdv_simulado/domain/repositories/sync_task_repository.dart';
import 'package:pdv_simulado/domain/usecases/process_payment_usecase.dart';
import 'package:pdv_simulado/platform/models/card_payment_result.dart';
import 'package:pdv_simulado/platform/models/connectivity_status.dart';
import 'package:pdv_simulado/platform/terminal_service.dart';

class MockOrderRepository extends Mock implements OrderRepository {}
class MockSyncTaskRepository extends Mock implements SyncTaskRepository {}
class MockTerminalService extends Mock implements TerminalService {}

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
    registerFallbackValue(SyncTask.create(id: 'fallback-task', orderId: 'fallback'));
  });

  late MockOrderRepository mockOrders;
  late MockSyncTaskRepository mockSyncTasks;
  late MockTerminalService mockTerminal;
  late ProcessPaymentUseCase useCase;
  late Order draftOrder;

  setUp(() {
    mockOrders = MockOrderRepository();
    mockSyncTasks = MockSyncTaskRepository();
    mockTerminal = MockTerminalService();
    useCase = ProcessPaymentUseCase(mockOrders, mockSyncTasks, mockTerminal);

    draftOrder = Order.create(
      id: 'order-1',
      items: [
        const CartItem(
          product: Product(id: 'p1', name: 'Café', priceCents: 500),
          quantity: 2,
        ),
      ],
    );

    when(() => mockOrders.update(any())).thenAnswer((_) async {});
    when(() => mockSyncTasks.save(any())).thenAnswer((_) async {});
    when(() => mockTerminal.printReceipt(any(), any()))
        .thenAnswer((_) async => true);
    when(() => mockTerminal.checkConnectivity())
        .thenAnswer((_) async => ConnectivityStatus.online);
  });

  test('APPROVED → order becomes PAID with authCode, receipt printed', () async {
    when(() => mockTerminal.requestCardPayment(
          orderId: any(named: 'orderId'),
          amountCents: any(named: 'amountCents'),
          forceOutcome: any(named: 'forceOutcome'),
        )).thenAnswer((_) async => const CardPaymentResult(
          status: PaymentStatus.approved,
          authCode: 'ABC123',
        ));

    final result = await useCase(draftOrder);

    expect(result.status, OrderStatus.paid);
    expect(result.paymentAuthCode, 'ABC123');
    verify(() => mockOrders.update(any())).called(1);
    verify(() => mockTerminal.printReceipt(any(), any())).called(1);
    verifyNever(() => mockSyncTasks.save(any()));
  });

  test('DECLINED → order becomes FAILED, no SyncTask created', () async {
    when(() => mockTerminal.requestCardPayment(
          orderId: any(named: 'orderId'),
          amountCents: any(named: 'amountCents'),
          forceOutcome: any(named: 'forceOutcome'),
        )).thenAnswer((_) async => const CardPaymentResult(
          status: PaymentStatus.declined,
        ));

    final result = await useCase(draftOrder);

    expect(result.status, OrderStatus.failed);
    verifyNever(() => mockSyncTasks.save(any()));
    verifyNever(() => mockTerminal.printReceipt(any(), any()));
  });

  test('TIMEOUT → order becomes PENDING, SyncTask created', () async {
    when(() => mockTerminal.requestCardPayment(
          orderId: any(named: 'orderId'),
          amountCents: any(named: 'amountCents'),
          forceOutcome: any(named: 'forceOutcome'),
        )).thenAnswer((_) async => const CardPaymentResult(
          status: PaymentStatus.timeout,
        ));

    final result = await useCase(draftOrder);

    expect(result.status, OrderStatus.pending);
    verify(() => mockOrders.update(any())).called(1);
    verify(() => mockSyncTasks.save(any())).called(1);
    verifyNever(() => mockTerminal.printReceipt(any(), any()));
  });

  test('ERROR → order becomes PENDING, SyncTask created', () async {
    when(() => mockTerminal.requestCardPayment(
          orderId: any(named: 'orderId'),
          amountCents: any(named: 'amountCents'),
          forceOutcome: any(named: 'forceOutcome'),
        )).thenAnswer((_) async => const CardPaymentResult(
          status: PaymentStatus.error,
          message: 'Channel error',
        ));

    final result = await useCase(draftOrder);

    expect(result.status, OrderStatus.pending);
    verify(() => mockSyncTasks.save(any())).called(1);
  });
}
