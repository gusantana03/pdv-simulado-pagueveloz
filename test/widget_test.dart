import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pdv_simulado/domain/entities/product.dart';
import 'package:pdv_simulado/domain/repositories/order_repository.dart';
import 'package:pdv_simulado/domain/repositories/product_repository.dart';
import 'package:pdv_simulado/domain/repositories/sync_task_repository.dart';
import 'package:pdv_simulado/main.dart';
import 'package:pdv_simulado/platform/terminal_service.dart';
import 'package:pdv_simulado/platform/models/card_payment_result.dart';
import 'package:pdv_simulado/platform/models/connectivity_status.dart';

class MockProductRepository extends Mock implements ProductRepository {}
class MockOrderRepository extends Mock implements OrderRepository {}
class MockSyncTaskRepository extends Mock implements SyncTaskRepository {}
class MockTerminalService extends Mock implements TerminalService {}

void main() {
  late MockProductRepository productRepo;
  late MockOrderRepository orderRepo;
  late MockSyncTaskRepository syncTaskRepo;
  late MockTerminalService terminal;

  setUp(() {
    productRepo = MockProductRepository();
    orderRepo = MockOrderRepository();
    syncTaskRepo = MockSyncTaskRepository();
    terminal = MockTerminalService();

    when(() => productRepo.getAll()).thenAnswer((_) async => [
          const Product(id: 'p1', name: 'Café Espresso', priceCents: 500),
          const Product(id: 'p2', name: 'Cappuccino', priceCents: 800),
        ]);
    when(() => terminal.checkConnectivity())
        .thenAnswer((_) async => ConnectivityStatus.online);
    when(() => terminal.requestCardPayment(
          orderId: any(named: 'orderId'),
          amountCents: any(named: 'amountCents'),
        )).thenAnswer((_) async => const CardPaymentResult(status: PaymentStatus.approved));
  });

  testWidgets('catalog screen shows products', (tester) async {
    await tester.pumpWidget(App(
      productRepo: productRepo,
      orderRepo: orderRepo,
      syncTaskRepo: syncTaskRepo,
      terminal: terminal,
    ));

    await tester.pumpAndSettle();

    expect(find.text('Catálogo'), findsOneWidget);
    expect(find.text('Café Espresso'), findsOneWidget);
    expect(find.text('Cappuccino'), findsOneWidget);
  });
}
