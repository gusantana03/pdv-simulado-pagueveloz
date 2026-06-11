import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/formatters.dart';
import '../../domain/entities/order.dart';
import '../../domain/usecases/receipt_builder.dart';
import '../../domain/usecases/refund_receipt_builder.dart';
import '../../domain/entities/sync_task.dart';
import '../../domain/enums/order_status.dart';
import '../../domain/enums/sync_status.dart';
import '../../state/dashboard/dashboard_bloc.dart';
import '../../state/dashboard/dashboard_event.dart';
import '../../state/dashboard/dashboard_state.dart';
import 'refund_screen.dart';
import '../../state/sync/sync_bloc.dart';
import '../../state/sync/sync_event.dart';
import '../../state/sync/sync_state.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    context.read<DashboardBloc>().add(DashboardRefreshRequested());
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<SyncBloc, SyncState>(
      listenWhen: (_, curr) => curr is SyncIdle || curr is SyncCompleted,
      listener: (context, state) {
        context.read<DashboardBloc>().add(DashboardRefreshRequested());
        if (state is SyncCompleted) {
          final msg = state.outcomes.join('\n');
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(msg),
              duration: const Duration(seconds: 5),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Dashboard'),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Atualizar',
              onPressed: () =>
                  context.read<DashboardBloc>().add(DashboardRefreshRequested()),
            ),
          ],
        ),
        body: BlocBuilder<DashboardBloc, DashboardState>(
          builder: (context, state) {
            if (state is DashboardLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state is DashboardError) {
              return Center(child: Text('Erro: ${state.message}'));
            }
            if (state is DashboardLoaded) {
              return _Body(state: state);
            }
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Body
// ---------------------------------------------------------------------------

enum _QueueTab { pending, paid, refunded }

class _Body extends StatefulWidget {
  final DashboardLoaded state;
  const _Body({required this.state});

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  _QueueTab _tab = _QueueTab.pending;

  @override
  Widget build(BuildContext context) {
    final totalOrders = widget.state.orderCounts.values.fold(0, (a, b) => a + b);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(title: 'Pedidos por status', trailing: '$totalOrders total'),
          const SizedBox(height: 12),
          _StatusGrid(counts: widget.state.orderCounts),
          const SizedBox(height: 28),
          // Segmented toggle
          SegmentedButton<_QueueTab>(
            showSelectedIcon: false,
            style: ButtonStyle(
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
            ),
            segments: [
              ButtonSegment(
                value: _QueueTab.pending,
                icon: const Icon(Icons.schedule_outlined, size: 16),
                label: Text('Pend. (${widget.state.pendingTasks.length})',
                    style: const TextStyle(fontSize: 11.5)),
              ),
              ButtonSegment(
                value: _QueueTab.paid,
                icon: const Icon(Icons.check_circle_outline, size: 16),
                label: Text('Pagas (${widget.state.paidOrders.length})',
                    style: const TextStyle(fontSize: 11.5)),
              ),
              ButtonSegment(
                value: _QueueTab.refunded,
                icon: const Icon(Icons.undo_outlined, size: 16),
                label: Text('Estorn. (${widget.state.refundedOrders.length})',
                    style: const TextStyle(fontSize: 11.5)),
              ),
            ],
            selected: {_tab},
            onSelectionChanged: (s) => setState(() => _tab = s.first),
          ),
          const SizedBox(height: 16),
          if (_tab == _QueueTab.pending)
            _SyncQueueSection(tasks: widget.state.pendingTasks)
          else if (_tab == _QueueTab.paid)
            _PaidOrdersList(orders: widget.state.paidOrders)
          else
            _RefundedOrdersList(orders: widget.state.refundedOrders),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String? trailing;
  const _SectionHeader({required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(title,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, letterSpacing: 0.4)),
        if (trailing != null)
          Text(trailing!,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Status grid
// ---------------------------------------------------------------------------

class _StatusGrid extends StatelessWidget {
  final Map<OrderStatus, int> counts;
  const _StatusGrid({required this.counts});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 100,
                child: _CountCard(
                  label: 'Pago',
                  count: counts[OrderStatus.paid] ?? 0,
                  color: const Color(0xFF388E3C),
                  icon: Icons.check_circle_outline,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 100,
                child: _CountCard(
                  label: 'Estornado',
                  count: counts[OrderStatus.refunded] ?? 0,
                  color: const Color(0xFF7B1FA2),
                  icon: Icons.undo_outlined,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 100,
                child: _CountCard(
                  label: 'Pendente',
                  count: counts[OrderStatus.pending] ?? 0,
                  color: const Color(0xFFF57C00),
                  icon: Icons.schedule_outlined,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 100,
                child: _CountCard(
                  label: 'Falhou',
                  count: counts[OrderStatus.failed] ?? 0,
                  color: const Color(0xFFD32F2F),
                  icon: Icons.cancel_outlined,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CountCard extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  final IconData icon;

  const _CountCard({
    required this.label,
    required this.count,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: color.withValues(alpha: 0.25), width: 1.5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Colored top accent bar
            Container(height: 4, color: color),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Icon(icon, color: color, size: 20),
                        Text(
                          '$count',
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            color: color,
                            height: 1,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade600,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Sync queue
// ---------------------------------------------------------------------------

class _SyncQueueSection extends StatelessWidget {
  final List<SyncTask> tasks;
  const _SyncQueueSection({required this.tasks});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          title: 'Fila de Sincronização',
          trailing: tasks.isEmpty
              ? null
              : '${tasks.length} pendente${tasks.length > 1 ? 's' : ''}',
        ),
        const SizedBox(height: 10),
        BlocBuilder<SyncBloc, SyncState>(
          builder: (context, syncState) {
            final processing = syncState is SyncProcessing;
            return SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: processing
                    ? null
                    : () => context.read<SyncBloc>().add(SyncRetryNow()),
                icon: processing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.sync, size: 18),
                label: Text(processing ? 'Processando…' : 'Reprocessar pendentes'),
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        if (tasks.isEmpty)
          _EmptyQueue()
        else
          ...tasks.map((task) => _SyncTaskTile(task: task)),
      ],
    );
  }
}

class _EmptyQueue extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Icon(Icons.check_circle_outline, size: 36, color: Colors.green.shade400),
          const SizedBox(height: 8),
          Text('Fila vazia', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.grey.shade700)),
          const SizedBox(height: 2),
          Text('Nenhum pedido pendente de reprocessamento.',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
        ],
      ),
    );
  }
}

class _SyncTaskTile extends StatelessWidget {
  final SyncTask task;
  const _SyncTaskTile({required this.task});

  String _statusLabel(SyncStatus s) {
    switch (s) {
      case SyncStatus.pending:
        return 'Pendente';
      case SyncStatus.retrying:
        return 'Tentando';
      case SyncStatus.done:
        return 'Concluído';
      case SyncStatus.failed:
        return 'Falhou';
    }
  }

  Color _statusColor(SyncStatus s) {
    switch (s) {
      case SyncStatus.pending:
        return Colors.orange.shade700;
      case SyncStatus.retrying:
        return Colors.blue.shade700;
      case SyncStatus.done:
        return Colors.green.shade700;
      case SyncStatus.failed:
        return Colors.red.shade700;
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(task.status);
    final isRetrying = task.status == SyncStatus.retrying;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                isRetrying ? Icons.sync : Icons.schedule_outlined,
                color: statusColor,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pedido ${task.orderId.substring(0, 8).toUpperCase()}',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Tentativa ${task.attempt} de 5',
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    _statusLabel(task.status),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: statusColor,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatTime(task.lastAttemptAt),
                  style: TextStyle(fontSize: 10, color: Colors.grey.shade400),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final local = dt.toLocal();
    return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }
}

// ---------------------------------------------------------------------------
// Paid orders list
// ---------------------------------------------------------------------------

class _PaidOrdersList extends StatelessWidget {
  final List<Order> orders;
  const _PaidOrdersList({required this.orders});

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 32),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          children: [
            Icon(Icons.receipt_long_outlined, size: 36, color: Colors.grey.shade400),
            const SizedBox(height: 8),
            Text('Nenhuma transação paga',
                style: TextStyle(fontWeight: FontWeight.w600, color: Colors.grey.shade700)),
            const SizedBox(height: 2),
            Text('As transações aprovadas aparecerão aqui.',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
          ],
        ),
      );
    }

    return Column(
      children: orders.map((order) => _PaidOrderTile(order: order)).toList(),
    );
  }
}

// ---------------------------------------------------------------------------
// Refunded orders list
// ---------------------------------------------------------------------------

class _RefundedOrdersList extends StatelessWidget {
  final List<Order> orders;
  const _RefundedOrdersList({required this.orders});

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 32),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          children: [
            Icon(Icons.undo_outlined, size: 36, color: Colors.grey.shade400),
            const SizedBox(height: 8),
            Text('Nenhum estorno',
                style: TextStyle(fontWeight: FontWeight.w600, color: Colors.grey.shade700)),
            const SizedBox(height: 2),
            Text('As transações estornadas aparecerão aqui.',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
          ],
        ),
      );
    }

    return Column(
      children: orders.map((o) => _RefundedOrderTile(order: o)).toList(),
    );
  }
}

class _RefundedOrderTile extends StatelessWidget {
  final Order order;
  const _RefundedOrderTile({required this.order});

  String _formatDateTime(DateTime dt) {
    final local = dt.toLocal();
    final d = local.day.toString().padLeft(2, '0');
    final m = local.month.toString().padLeft(2, '0');
    final h = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '$d/$m/${local.year}  $h:$min';
  }

  void _showRefundReceipt(BuildContext context) {
    final lines = buildRefundReceiptLines(order);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        builder: (_, controller) => Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Comprovante de Estorno',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                controller: controller,
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                itemCount: lines.length,
                itemBuilder: (_, i) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(
                    lines[i],
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const purple = Color(0xFF7B1FA2);

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => _showRefundReceipt(context),
        child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: purple.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.undo_outlined, color: purple, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pedido ${order.id.substring(0, 8).toUpperCase()}',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    order.refundAuthCode != null
                        ? 'Estorno auth: ${order.refundAuthCode}'
                        : 'Auth pagamento: ${order.paymentAuthCode ?? "-"}',
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    order.refundedAt != null
                        ? 'Estornado em: ${_formatDateTime(order.refundedAt!)}'
                        : _formatDateTime(order.createdAt),
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade400),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              formatCents(order.totalCents),
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: purple,
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Paid orders list
// ---------------------------------------------------------------------------

class _PaidOrderTile extends StatelessWidget {
  final Order order;
  const _PaidOrderTile({required this.order});

  String _formatDateTime(DateTime dt) {
    final local = dt.toLocal();
    final d = local.day.toString().padLeft(2, '0');
    final m = local.month.toString().padLeft(2, '0');
    final h = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '$d/$m/${local.year}  $h:$min';
  }

  void _showReceipt(BuildContext context) {
    final lines = buildReceiptLines(order);
    // Captura o context externo para usar nas ações de estorno dentro do modal.
    final outerContext = context;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        builder: (_, controller) => Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Cupom Fiscal',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                controller: controller,
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                itemCount: lines.length,
                itemBuilder: (_, i) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(
                    lines[i],
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(outerContext);
                    _showRefundConfirmDialog(outerContext);
                  },
                  icon: const Icon(Icons.undo_outlined),
                  label: const Text('Solicitar Estorno'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF7B1FA2),
                    side: const BorderSide(color: Color(0xFF7B1FA2)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showRefundConfirmDialog(BuildContext context) {
    showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Confirmar Estorno'),
        content: Text(
          'Deseja estornar o pedido ${order.id.substring(0, 8).toUpperCase()} '
          'no valor de ${formatCents(order.totalCents)}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    ).then((confirmed) {
      if (confirmed == true && context.mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => RefundScreen(order: order)),
        ).then((_) {
          if (context.mounted) {
            context.read<DashboardBloc>().add(DashboardRefreshRequested());
          }
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF388E3C);

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => _showReceipt(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: green.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.check, color: green, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pedido ${order.id.substring(0, 8).toUpperCase()}',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      order.paymentAuthCode != null
                          ? 'Auth: ${order.paymentAuthCode}'
                          : 'Sem código de autorização',
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _formatDateTime(order.createdAt),
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade400),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatCents(order.totalCents),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: green,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GestureDetector(
                        onTap: () => _showRefundConfirmDialog(context),
                        child: Icon(Icons.undo_outlined, size: 16, color: Colors.purple.shade400),
                      ),
                      const SizedBox(width: 6),
                      Icon(Icons.receipt_long_outlined, size: 14, color: Colors.grey.shade400),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

