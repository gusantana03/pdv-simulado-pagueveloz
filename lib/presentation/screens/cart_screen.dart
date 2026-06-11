import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/formatters.dart';
import '../../state/cart/cart_bloc.dart';
import '../../state/cart/cart_event.dart';
import '../../state/cart/cart_state.dart';
import '../widgets/cart_item_tile.dart';
import 'payment_screen.dart';

// StatefulWidget porque o TextEditingController do campo de desconto exige dispose().
class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _discountController = TextEditingController();

  @override
  void dispose() {
    _discountController.dispose();
    super.dispose();
  }

  void _applyDiscount(BuildContext context) {
    final raw = _discountController.text.replaceAll(',', '.');
    final value = double.tryParse(raw) ?? 0.0;
    final cents = (value * 100).round();
    context.read<CartBloc>().add(CartDiscountApplied(cents));
  }

  Future<void> _onPay() async {
    final cart = context.read<CartBloc>().state;
    final outcome = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Simular Pagamento'),
        content: const Text('Escolha o resultado da transação:'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'APPROVED'),
            child: const Text('Aprovado'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'DECLINED'),
            child: const Text('Recusado'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'TIMEOUT'),
            child: const Text('Timeout'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'RANDOM'),
            child: const Text('Aleatório'),
          ),
        ],
      ),
    );

    if (!mounted || outcome == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PaymentScreen(
          items: cart.items,
          discountCents: cart.discountCents,
          forceOutcome: outcome,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Carrinho')),
      body: BlocBuilder<CartBloc, CartState>(
        builder: (context, cart) {
          if (cart.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.shopping_cart_outlined, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('Carrinho vazio', style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }

          return Column(
            children: [
              Expanded(
                child: ListView.separated(
                  itemCount: cart.items.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final item = cart.items[index];
                    return CartItemTile(
                      item: item,
                      onAdd: () =>
                          context.read<CartBloc>().add(CartItemAdded(item.product)),
                      onRemove: () =>
                          context.read<CartBloc>().add(CartItemRemoved(item.product.id)),
                    );
                  },
                ),
              ),
              const Divider(height: 1),
              _TotalsPanel(
                cart: cart,
                discountController: _discountController,
                onApplyDiscount: _applyDiscount,
                onPay: _onPay,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TotalsPanel extends StatelessWidget {
  final CartState cart;
  final TextEditingController discountController;
  final void Function(BuildContext) onApplyDiscount;
  final VoidCallback onPay;

  const _TotalsPanel({
    required this.cart,
    required this.discountController,
    required this.onApplyDiscount,
    required this.onPay,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: Column(
        children: [
          _TotalRow('Subtotal', cart.subtotalCents),
          _TotalRow('Taxa (10%)', cart.serviceFeeCents),
          if (cart.discountCents > 0)
            _TotalRow('Desconto', -cart.discountCents, color: Colors.green),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: discountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Desconto (R\$)',
                    prefixText: 'R\$ ',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: (_) => onApplyDiscount(context),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.tonal(
                onPressed: () => onApplyDiscount(context),
                child: const Text('Aplicar'),
              ),
            ],
          ),
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              Text(
                formatCents(cart.totalCents),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onPay,
              icon: const Icon(Icons.credit_card),
              label: const Text('Pagar com Cartão'),
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  final String label;
  final int cents;
  final Color? color;

  const _TotalRow(this.label, this.cents, {this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.black54)),
          Text(
            cents < 0 ? '-${formatCents(-cents)}' : formatCents(cents),
            style: TextStyle(color: color),
          ),
        ],
      ),
    );
  }
}
