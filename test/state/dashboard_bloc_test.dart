import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pdv_simulado/domain/entities/cart_item.dart';
import 'package:pdv_simulado/domain/entities/order.dart';
import 'package:pdv_simulado/domain/entities/product.dart';
import 'package:pdv_simulado/domain/entities/sync_task.dart';
import 'package:pdv_simulado/domain/enums/order_status.dart';
import 'package:pdv_simulado/domain/repositories/order_repository.dart';
import 'package:pdv_simulado/domain/repositories/sync_task_repository.dart';
import 'package:pdv_simulado/state/dashboard/dashboard_bloc.dart';
import 'package:pdv_simulado/state/dashboard/dashboard_event.dart';
import 'package:pdv_simulado/state/dashboard/dashboard_state.dart';

class MockOrderRepository extends Mock implements OrderRepository {}
class MockSyncTaskRepository extends Mock implements SyncTaskRepository {}

void main() {
  late MockOrderRepository mockOrders;
  late MockSyncTaskRepository mockSyncTasks;

  const product = Product(id: 'p1', name: 'Café', priceCents: 500);
  final paidOrder = Order.create(
    id: 'o1',
    items: [const CartItem(product: product, quantity: 1)],
  ).copyWith(status: OrderStatus.paid);

  final pendingTask = SyncTask.create(id: 'st1', orderId: 'o2');

  setUpAll(() {
    registerFallbackValue(paidOrder);
    registerFallbackValue(pendingTask);
    registerFallbackValue(OrderStatus.draft);
  });

  setUp(() {
    mockOrders = MockOrderRepository();
    mockSyncTasks = MockSyncTaskRepository();
  });

  group('DashboardBloc', () {
    blocTest<DashboardBloc, DashboardState>(
      'DashboardRefreshRequested emits Loading then Loaded with correct counts',
      build: () {
        when(() => mockOrders.getAll()).thenAnswer((_) async => [paidOrder]);
        when(() => mockOrders.getByStatus(any()))
            .thenAnswer((_) async => [paidOrder]);
        when(() => mockSyncTasks.getPending())
            .thenAnswer((_) async => [pendingTask]);
        return DashboardBloc(mockOrders, mockSyncTasks);
      },
      act: (b) => b.add(DashboardRefreshRequested()),
      expect: () => [
        isA<DashboardLoading>(),
        isA<DashboardLoaded>()
            .having((s) => s.orderCounts[OrderStatus.paid], 'paid count', 1)
            .having((s) => s.orderCounts[OrderStatus.pending], 'pending count', 0)
            .having((s) => s.pendingTasks.length, 'pending tasks', 1)
            .having((s) => s.paidOrders.length, 'paid orders', 1),
      ],
    );

    blocTest<DashboardBloc, DashboardState>(
      'DashboardRefreshRequested emits Loading then DashboardError on failure',
      build: () {
        when(() => mockOrders.getAll()).thenThrow(Exception('db error'));
        return DashboardBloc(mockOrders, mockSyncTasks);
      },
      act: (b) => b.add(DashboardRefreshRequested()),
      expect: () => [isA<DashboardLoading>(), isA<DashboardError>()],
    );
  });
}
