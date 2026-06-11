import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/formatters.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/entities/order.dart';
import '../../domain/repositories/order_repository.dart';
import '../../domain/repositories/sync_task_repository.dart';
import '../../domain/usecases/place_order_usecase.dart';
import '../../domain/usecases/process_payment_usecase.dart';
import '../../domain/usecases/receipt_builder.dart';
import '../../platform/terminal_service.dart';
import '../../state/cart/cart_bloc.dart';
import '../../state/cart/cart_event.dart';
import '../../state/order/order_bloc.dart';
import '../../state/order/order_event.dart';
import '../../state/order/order_state.dart';

// StatefulWidget porque cria e gerencia o ciclo de vida do OrderBloc localmente.
class PaymentScreen extends StatefulWidget {
  final List<CartItem> items;
  final int discountCents;
  final String? forceOutcome;

  const PaymentScreen({
    super.key,
    required this.items,
    required this.discountCents,
    this.forceOutcome,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  late final OrderBloc _bloc;

  @override
  void initState() {
    super.initState();
    _bloc = OrderBloc(
      PlaceOrderUseCase(context.read<OrderRepository>()),
      ProcessPaymentUseCase(
        context.read<OrderRepository>(),
        context.read<SyncTaskRepository>(),
        context.read<TerminalService>(),
      ),
    )..add(OrderPaymentRequested(
        items: widget.items,
        discountCents: widget.discountCents,
        forceOutcome: widget.forceOutcome,
      ));
  }

  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  void _goToCatalog() {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _bloc,
      child: BlocConsumer<OrderBloc, OrderState>(
        listenWhen: (_, state) => state is OrderPaid || state is OrderPending,
        listener: (context, _) => context.read<CartBloc>().add(CartCleared()),
        builder: (context, state) {
          return PopScope(
            // Só permite pop nativo quando DECLINED (volta ao carrinho com itens intactos).
            // Durante OrderProcessing o back é bloqueado para evitar pedido órfão no DB.
            canPop: state is OrderDeclined,
            onPopInvokedWithResult: (didPop, _) {
              if (didPop || state is OrderProcessing) return;
              _goToCatalog();
            },
            child: Scaffold(
              appBar: AppBar(title: const Text('Pagamento')),
              body: switch (state) {
                OrderProcessing() => _Processing(),
                OrderPaid()      => _Result.paid(state.order, _goToCatalog),
                OrderDeclined()  => _Result.declined(state.order, () => Navigator.of(context).pop()),
                OrderPending()   => _Result.pending(state.order, _goToCatalog),
                OrderError()     => _ErrorView(state.message),
                _                => const SizedBox.shrink(),
              },
            ),
          );
        },
      ),
    );
  }
}

class _Processing extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 24),
          Text('Processando pagamento...', style: TextStyle(fontSize: 16)),
          SizedBox(height: 8),
          Text('Por favor, aguarde', style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }
}

class _Result extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final Order order;
  final String buttonLabel;
  final VoidCallback onButton;
  final bool showReceipt;

  const _Result({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.order,
    required this.buttonLabel,
    required this.onButton,
    this.showReceipt = false,
  });

  factory _Result.paid(Order order, VoidCallback onNew) => _Result(
        icon: Icons.check_circle_outline,
        color: Colors.green,
        title: 'Pagamento Aprovado!',
        subtitle: 'Auth: ${order.paymentAuthCode ?? "-"}',
        order: order,
        buttonLabel: 'Novo Pedido',
        onButton: onNew,
        showReceipt: true,
      );

  factory _Result.declined(Order order, VoidCallback onRetry) => _Result(
        icon: Icons.cancel_outlined,
        color: Colors.red,
        title: 'Pagamento Recusado',
        subtitle: 'Verifique o cartão e tente novamente.',
        order: order,
        buttonLabel: 'Tentar Novamente',
        onButton: onRetry,
      );

  factory _Result.pending(Order order, VoidCallback onOk) => _Result(
        icon: Icons.schedule_outlined,
        color: Colors.orange,
        title: 'Pagamento Pendente',
        subtitle: 'Sem conexão. O pagamento será reprocessado quando a rede voltar.',
        order: order,
        buttonLabel: 'Ok',
        onButton: onOk,
      );

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 16),
          Icon(icon, size: 80, color: color),
          const SizedBox(height: 16),
          Text(title,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 8),
          Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 24),
          _OrderSummaryCard(order: order),
          if (showReceipt) ...[
            const SizedBox(height: 16),
            _ReceiptCard(order: order),
          ],
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: FilledButton(onPressed: onButton, child: Text(buttonLabel)),
          ),
        ],
      ),
    );
  }
}

class _OrderSummaryCard extends StatelessWidget {
  final Order order;
  const _OrderSummaryCard({required this.order});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pedido #${order.id.substring(0, 8)}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            const Divider(height: 16),
            _row('Subtotal', formatCents(order.subtotalCents)),
            _row('Taxa (10%)', formatCents(order.serviceFeeCents)),
            if (order.discountCents > 0)
              _row('Desconto', '-${formatCents(order.discountCents)}',
                  color: Colors.green),
            const Divider(height: 16),
            _row('Total', formatCents(order.totalCents), bold: true),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false, Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: TextStyle(fontWeight: bold ? FontWeight.bold : null)),
            Text(value,
                style: TextStyle(
                    fontWeight: bold ? FontWeight.bold : null, color: color)),
          ],
        ),
      );
}

class _ReceiptCard extends StatelessWidget {
  final Order order;
  const _ReceiptCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final lines = buildReceiptLines(order);
    return Card(
      color: Colors.grey.shade100,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Recibo', style: TextStyle(fontWeight: FontWeight.bold)),
            const Divider(height: 12),
            for (final line in lines)
              Text(line, style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  const _ErrorView(this.message);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            const Text('Erro', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
              child: const Text('Voltar'),
            ),
          ],
        ),
      ),
    );
  }
}
