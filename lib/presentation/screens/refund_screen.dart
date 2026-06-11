import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/formatters.dart';
import '../../domain/entities/order.dart';
import '../../domain/repositories/order_repository.dart';
import '../../domain/usecases/refund_receipt_builder.dart';
import '../../domain/usecases/request_refund_usecase.dart';
import '../../platform/terminal_service.dart';
import '../../state/refund/refund_bloc.dart';
import '../../state/refund/refund_event.dart';
import '../../state/refund/refund_state.dart';

// Tela de estorno. Recebe o pedido pago, processa o estorno e exibe o resultado.
// Segue o mesmo padrão do PaymentScreen: StatefulWidget que cria e gerencia
// o RefundBloc localmente.
class RefundScreen extends StatefulWidget {
  final Order order;

  const RefundScreen({super.key, required this.order});

  @override
  State<RefundScreen> createState() => _RefundScreenState();
}

class _RefundScreenState extends State<RefundScreen> {
  late final RefundBloc _bloc;

  @override
  void initState() {
    super.initState();
    _bloc = RefundBloc(
      RequestRefundUseCase(
        context.read<OrderRepository>(),
        context.read<TerminalService>(),
      ),
    )..add(RefundStarted(widget.order));
  }

  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _bloc,
      child: Scaffold(
        appBar: AppBar(title: const Text('Estorno')),
        body: BlocBuilder<RefundBloc, RefundState>(
          builder: (context, state) {
            if (state is RefundProcessing) return _Processing();
            if (state is RefundApproved) {
              return _Result.approved(state.order, () => Navigator.pop(context));
            }
            if (state is RefundDeclined) {
              return _Result.declined(state.message, () => Navigator.pop(context));
            }
            if (state is RefundError) return _ErrorView(state.message);
            return const SizedBox.shrink();
          },
        ),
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
          Text('Processando estorno...', style: TextStyle(fontSize: 16)),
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
  final Order? order;
  final bool showReceipt;
  final VoidCallback onClose;

  const _Result({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onClose,
    this.order,
    this.showReceipt = false,
  });

  factory _Result.approved(Order order, VoidCallback onClose) => _Result(
        icon: Icons.check_circle_outline,
        color: Colors.green,
        title: 'Estorno Aprovado!',
        subtitle: 'Auth estorno: ${order.refundAuthCode ?? "-"}',
        order: order,
        showReceipt: true,
        onClose: onClose,
      );

  factory _Result.declined(String message, VoidCallback onClose) => _Result(
        icon: Icons.cancel_outlined,
        color: Colors.red,
        title: 'Estorno Recusado',
        subtitle: message,
        onClose: onClose,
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
              style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 8),
          Text(subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey)),
          if (order != null) ...[
            const SizedBox(height: 24),
            _OrderSummaryCard(order: order!),
          ],
          if (showReceipt && order != null) ...[
            const SizedBox(height: 16),
            _RefundReceiptCard(order: order!),
          ],
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: onClose,
              child: const Text('Fechar'),
            ),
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
            _row('Total estornado', formatCents(order.totalCents), bold: true),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false, Color? color}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style:
                    TextStyle(fontWeight: bold ? FontWeight.bold : null)),
            Text(value,
                style: TextStyle(
                    fontWeight: bold ? FontWeight.bold : null,
                    color: color)),
          ],
        ),
      );
}

// Exibe o comprovante de estorno no formato "cupom de impressora" (monospace).
// Usa o mesmo buildRefundReceiptLines que o PrintService envia ao terminal,
// garantindo que o que o cliente vê na tela é idêntico ao que foi impresso.
class _RefundReceiptCard extends StatelessWidget {
  final Order order;
  const _RefundReceiptCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final lines = buildRefundReceiptLines(order);
    return Card(
      color: Colors.grey.shade100,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Comprovante de Estorno',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const Divider(height: 12),
            for (final line in lines)
              Text(line,
                  style: const TextStyle(
                      fontFamily: 'monospace', fontSize: 12)),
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
            const Text('Erro no Estorno',
                style:
                    TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Fechar'),
            ),
          ],
        ),
      ),
    );
  }
}
