import '../../domain/entities/order.dart';
import '../../domain/entities/sync_task.dart';
import '../../domain/enums/order_status.dart';

abstract class DashboardState {}

class DashboardLoading extends DashboardState {}

class DashboardLoaded extends DashboardState {
  final Map<OrderStatus, int> orderCounts;
  final List<SyncTask> pendingTasks;
  final List<Order> paidOrders;
  final List<Order> refundedOrders;

  DashboardLoaded({
    required this.orderCounts,
    required this.pendingTasks,
    required this.paidOrders,
    required this.refundedOrders,
  });
}

class DashboardError extends DashboardState {
  final String message;
  DashboardError(this.message);
}
