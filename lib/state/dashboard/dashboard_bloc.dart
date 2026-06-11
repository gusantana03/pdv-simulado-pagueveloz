import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/enums/order_status.dart';
import '../../domain/repositories/order_repository.dart';
import '../../domain/repositories/sync_task_repository.dart';
import 'dashboard_event.dart';
import 'dashboard_state.dart';

// Agrega dados de pedidos e tarefas de sincronização para a tela de observabilidade.
// Não possui estado próprio — apenas consulta repositórios e emite o resultado.
class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  final OrderRepository _orders;
  final SyncTaskRepository _syncTasks;

  DashboardBloc(this._orders, this._syncTasks) : super(DashboardLoading()) {
    on<DashboardRefreshRequested>(_onRefresh);
  }

  // `for (final s in ...) s: ...` cria o Map inline — equivale a um loop.
  Future<void> _onRefresh(
    DashboardRefreshRequested event,
    Emitter<DashboardState> emit,
  ) async {
    emit(DashboardLoading());
    try {
      final allOrders = await _orders.getAll();
      final counts = {
        for (final s in OrderStatus.values)
          s: allOrders.where((o) => o.status == s).length,
      };
      final pending = await _syncTasks.getPending();
      final paid = await _orders.getByStatus(OrderStatus.paid);
      final refunded = await _orders.getByStatus(OrderStatus.refunded);
      emit(DashboardLoaded(
        orderCounts: counts,
        pendingTasks: pending,
        paidOrders: paid,
        refundedOrders: refunded,
      ));
    } catch (e) {
      emit(DashboardError(e.toString()));
    }
  }
}
