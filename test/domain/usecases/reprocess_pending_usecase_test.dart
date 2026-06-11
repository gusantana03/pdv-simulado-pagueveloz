import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pdv_simulado/domain/entities/cart_item.dart';
import 'package:pdv_simulado/domain/entities/order.dart';
import 'package:pdv_simulado/domain/entities/product.dart';
import 'package:pdv_simulado/domain/entities/sync_task.dart';
import 'package:pdv_simulado/domain/enums/order_status.dart';
import 'package:pdv_simulado/domain/enums/sync_status.dart';
import 'package:pdv_simulado/domain/repositories/order_repository.dart';
import 'package:pdv_simulado/domain/repositories/sync_task_repository.dart';
import 'package:pdv_simulado/domain/usecases/reprocess_pending_usecase.dart';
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
  late ReprocessPendingUseCase useCase;

  final order = Order.create(
    id: 'order-1',
    items: [
      const CartItem(
        product: Product(id: 'p1', name: 'Café', priceCents: 500),
        quantity: 1,
      ),
    ],
  );

  final pendingTask = SyncTask(
    id: 'task-1',
    orderId: 'order-1',
    status: SyncStatus.pending,
    attempt: 0,
    lastAttemptAt: DateTime.now(),
  );

  setUp(() {
    mockOrders = MockOrderRepository();
    mockSyncTasks = MockSyncTaskRepository();
    mockTerminal = MockTerminalService();
    useCase = ReprocessPendingUseCase(mockOrders, mockSyncTasks, mockTerminal);

    when(() => mockOrders.update(any())).thenAnswer((_) async {});
    when(() => mockSyncTasks.update(any())).thenAnswer((_) async {});
    when(() => mockTerminal.printReceipt(any(), any()))
        .thenAnswer((_) async => true);
    when(() => mockOrders.getById('order-1'))
        .thenAnswer((_) async => order);
  });

  test('does nothing when OFFLINE', () async {
    when(() => mockTerminal.checkConnectivity())
        .thenAnswer((_) async => ConnectivityStatus.offline);
    when(() => mockSyncTasks.getPending()).thenAnswer((_) async => []);

    await useCase();

    verifyNever(() => mockSyncTasks.getPending());
  });

  test('ONLINE + APPROVED → order PAID, task DONE', () async {
    when(() => mockTerminal.checkConnectivity())
        .thenAnswer((_) async => ConnectivityStatus.online);
    when(() => mockSyncTasks.getPending())
        .thenAnswer((_) async => [pendingTask]);
    when(() => mockTerminal.requestCardPayment(
          orderId: any(named: 'orderId'),
          amountCents: any(named: 'amountCents'),
        )).thenAnswer((_) async => const CardPaymentResult(
          status: PaymentStatus.approved,
          authCode: 'XYZ789',
        ));

    await useCase();

    final captured = verify(() => mockOrders.update(captureAny())).captured;
    final updatedOrder = captured.last as Order;
    expect(updatedOrder.status, OrderStatus.paid);
    expect(updatedOrder.paymentAuthCode, 'XYZ789');

    final taskCaptured =
        verify(() => mockSyncTasks.update(captureAny())).captured;
    final finalTask = taskCaptured.last as SyncTask;
    expect(finalTask.status, SyncStatus.done);
  });

  test('ONLINE + DECLINED → order FAILED, task FAILED', () async {
    when(() => mockTerminal.checkConnectivity())
        .thenAnswer((_) async => ConnectivityStatus.online);
    when(() => mockSyncTasks.getPending())
        .thenAnswer((_) async => [pendingTask]);
    when(() => mockTerminal.requestCardPayment(
          orderId: any(named: 'orderId'),
          amountCents: any(named: 'amountCents'),
        )).thenAnswer((_) async => const CardPaymentResult(
          status: PaymentStatus.declined,
        ));

    await useCase();

    final taskCaptured =
        verify(() => mockSyncTasks.update(captureAny())).captured;
    final finalTask = taskCaptured.last as SyncTask;
    expect(finalTask.status, SyncStatus.failed);
  });

  test('task at max attempts is marked FAILED without calling terminal', () async {
    final exhaustedTask = SyncTask(
      id: 'task-2',
      orderId: 'order-1',
      status: SyncStatus.retrying,
      attempt: ReprocessPendingUseCase.maxAttempts,
      lastAttemptAt: DateTime.now(),
    );

    when(() => mockTerminal.checkConnectivity())
        .thenAnswer((_) async => ConnectivityStatus.online);
    when(() => mockSyncTasks.getPending())
        .thenAnswer((_) async => [exhaustedTask]);

    await useCase();

    verifyNever(() => mockTerminal.requestCardPayment(
          orderId: any(named: 'orderId'),
          amountCents: any(named: 'amountCents'),
        ));
    final taskCaptured =
        verify(() => mockSyncTasks.update(captureAny())).captured;
    final finalTask = taskCaptured.last as SyncTask;
    expect(finalTask.status, SyncStatus.failed);
  });
}
