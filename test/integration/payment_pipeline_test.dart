import 'package:mocktail/mocktail.dart';
import 'package:pdv_simulado/data/daos/product_dao.dart';
import 'package:pdv_simulado/data/repositories/sqlite_order_repository.dart';
import 'package:pdv_simulado/data/repositories/sqlite_sync_task_repository.dart';
import 'package:pdv_simulado/domain/entities/cart_item.dart';
import 'package:pdv_simulado/domain/entities/order.dart';
import 'package:pdv_simulado/domain/entities/product.dart';
import 'package:pdv_simulado/domain/entities/sync_task.dart';
import 'package:pdv_simulado/domain/enums/order_status.dart';
import 'package:pdv_simulado/domain/enums/sync_status.dart';
import 'package:pdv_simulado/domain/usecases/place_order_usecase.dart';
import 'package:pdv_simulado/domain/usecases/process_payment_usecase.dart';
import 'package:pdv_simulado/domain/usecases/reprocess_pending_usecase.dart';
import 'package:pdv_simulado/platform/models/card_payment_result.dart';
import 'package:pdv_simulado/platform/models/connectivity_status.dart';
import 'package:pdv_simulado/platform/terminal_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:test/test.dart';

import '../helpers/database_test_helper.dart';

class MockTerminalService extends Mock implements TerminalService {}

void main() {
  late Database db;
  late SqliteOrderRepository orderRepo;
  late SqliteSyncTaskRepository syncRepo;
  late MockTerminalService terminal;

  const product = Product(id: 'p1', name: 'Café Espresso', priceCents: 500);
  const cart = [CartItem(product: product, quantity: 2)];

  setUpAll(() {
    registerFallbackValue(Order.create(id: 'fb', items: [], discountCents: 0));
    registerFallbackValue(SyncTask.create(id: 'fb', orderId: 'fb'));
  });

  setUp(() async {
    db = await openTestDatabase();
    final helper = TestDatabaseHelper(db);
    orderRepo = SqliteOrderRepository(helper);
    syncRepo = SqliteSyncTaskRepository(helper);
    terminal = MockTerminalService();

    await ProductDao(db).insert(product);

    when(() => terminal.checkConnectivity())
        .thenAnswer((_) async => ConnectivityStatus.online);
    when(() => terminal.printReceipt(any(), any()))
        .thenAnswer((_) async => true);
  });

  tearDown(() async => db.close());

  test('pipeline: TIMEOUT → PENDING → ONLINE → APPROVED → PAID + print', () async {
    final order = await PlaceOrderUseCase(orderRepo)(
      items: cart,
      discountCents: 0,
    );

    expect(order.status, OrderStatus.pending);
    expect(order.subtotalCents, 1000); // 2 × 500
    expect(order.serviceFeeCents, 100); // 10%
    expect(order.totalCents, 1100);

    when(() => terminal.requestCardPayment(
          orderId: any(named: 'orderId'),
          amountCents: any(named: 'amountCents'),
          forceOutcome: any(named: 'forceOutcome'),
        )).thenAnswer((_) async =>
            const CardPaymentResult(status: PaymentStatus.timeout));

    final pending = await ProcessPaymentUseCase(orderRepo, syncRepo, terminal)(
      order,
      forceOutcome: 'TIMEOUT',
    );

    expect(pending.status, OrderStatus.pending);

    final tasks = await syncRepo.getPending();
    expect(tasks.length, 1);
    expect(tasks.first.orderId, order.id);
    expect(tasks.first.status, SyncStatus.pending);
    expect(tasks.first.attempt, 0);

    when(() => terminal.requestCardPayment(
          orderId: any(named: 'orderId'),
          amountCents: any(named: 'amountCents'),
        )).thenAnswer((_) async => const CardPaymentResult(
          status: PaymentStatus.approved,
          authCode: 'ABC123',
        ));

    await ReprocessPendingUseCase(orderRepo, syncRepo, terminal)();

    final paid = await orderRepo.getById(order.id);
    expect(paid?.status, OrderStatus.paid);
    expect(paid?.paymentAuthCode, 'ABC123');

    final remaining = await syncRepo.getPending();
    expect(remaining, isEmpty);

    verify(() => terminal.printReceipt(order.id, any())).called(1);
  });

  test('reprocess marks order FAILED after maxAttempts', () async {
    final order = await PlaceOrderUseCase(orderRepo)(
      items: cart,
      discountCents: 0,
    );

    when(() => terminal.requestCardPayment(
          orderId: any(named: 'orderId'),
          amountCents: any(named: 'amountCents'),
          forceOutcome: any(named: 'forceOutcome'),
        )).thenAnswer((_) async =>
            const CardPaymentResult(status: PaymentStatus.timeout));

    await ProcessPaymentUseCase(orderRepo, syncRepo, terminal)(
      order,
      forceOutcome: 'TIMEOUT',
    );

    final task = (await syncRepo.getPending()).first;
    await syncRepo.update(task.copyWith(
      attempt: ReprocessPendingUseCase.maxAttempts,
      lastAttemptAt: DateTime.now(),
    ));

    // Mesmo que o terminal aprovasse, uma tarefa no limite de tentativas não deve chamá-lo.
    when(() => terminal.requestCardPayment(
          orderId: any(named: 'orderId'),
          amountCents: any(named: 'amountCents'),
        )).thenAnswer((_) async =>
            const CardPaymentResult(status: PaymentStatus.approved));

    await ReprocessPendingUseCase(orderRepo, syncRepo, terminal)();

    final failed = await orderRepo.getById(order.id);
    expect(failed?.status, OrderStatus.failed);
    verifyNever(() => terminal.printReceipt(any(), any()));
  });

  test('reprocess skips all tasks when OFFLINE', () async {
    when(() => terminal.checkConnectivity())
        .thenAnswer((_) async => ConnectivityStatus.offline);

    await ReprocessPendingUseCase(orderRepo, syncRepo, terminal)();

    verifyNever(() => terminal.requestCardPayment(
          orderId: any(named: 'orderId'),
          amountCents: any(named: 'amountCents'),
        ));
  });
}
