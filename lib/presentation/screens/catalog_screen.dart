import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../state/catalog/catalog_bloc.dart';
import '../../state/catalog/catalog_event.dart';
import '../../state/catalog/catalog_state.dart';
import '../../state/cart/cart_bloc.dart';
import '../../state/cart/cart_event.dart';
import '../../state/cart/cart_state.dart';
import '../widgets/product_card.dart';
import 'cart_screen.dart';
import 'dashboard_screen.dart';

// Primeira tela do app. StatelessWidget porque não guarda estado local —
// apenas reage aos estados emitidos pelos BLoCs.
class CatalogScreen extends StatelessWidget {
  const CatalogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Catálogo'),
        actions: [
          IconButton(
            icon: const Icon(Icons.bar_chart_outlined),
            tooltip: 'Dashboard',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DashboardScreen()),
            ),
          ),
          BlocBuilder<CartBloc, CartState>(
            builder: (context, cart) => Stack(
              alignment: Alignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.shopping_cart_outlined),
                  onPressed: cart.isEmpty
                      ? null
                      : () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const CartScreen()),
                          ),
                ),
                if (cart.itemCount > 0)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: CircleAvatar(
                      radius: 9,
                      backgroundColor: Theme.of(context).colorScheme.error,
                      child: Text(
                        '${cart.itemCount}',
                        style: const TextStyle(fontSize: 10, color: Colors.white),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      body: BlocBuilder<CatalogBloc, CatalogState>(
        builder: (context, state) {
          if (state is CatalogLoading || state is CatalogInitial) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is CatalogError) {
            return Center(child: Text('Erro: ${state.message}'));
          }
          if (state is CatalogReady) {
            if (state.products.isEmpty) {
              return const Center(child: Text('Nenhum produto. Toque em + para adicionar.'));
            }
            // BlocBuilder aninhado: cada card sabe sua quantidade no carrinho sem
            // reconstruir o catálogo inteiro ao adicionar ou remover itens.
            return BlocBuilder<CartBloc, CartState>(
              builder: (context, cart) => GridView.builder(
                padding: const EdgeInsets.all(12),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.85,
                ),
                itemCount: state.products.length,
                itemBuilder: (context, index) {
                  final product = state.products[index];
                  final quantity = cart.items
                          .where((i) => i.product.id == product.id)
                          .firstOrNull
                          ?.quantity ??
                      0;
                  return ProductCard(
                    product: product,
                    quantityInCart: quantity,
                    onAdd: () => context.read<CartBloc>().add(CartItemAdded(product)),
                    onRemove: () =>
                        context.read<CartBloc>().add(CartItemRemoved(product.id)),
                    onDelete: () => _confirmDelete(context, product.id, product.name),
                  );
                },
              ),
            );
          }
          return const SizedBox.shrink();
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddProductDialog(context),
        tooltip: 'Novo produto',
        child: const Icon(Icons.add),
      ),
    );
  }

  void _confirmDelete(BuildContext context, String productId, String name) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remover produto'),
        content: Text('Remover "$name" do catálogo?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () {
              context.read<CatalogBloc>().add(CatalogProductDeleted(productId));
              Navigator.pop(ctx);
            },
            child: const Text('Remover'),
          ),
        ],
      ),
    );
  }

  void _showAddProductDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Novo produto'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Nome'),
                textCapitalization: TextCapitalization.words,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Informe o nome' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: priceCtrl,
                decoration: const InputDecoration(
                  labelText: 'Preço (R\$)',
                  hintText: 'Ex: 5,90',
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Informe o preço';
                  final normalized = v.trim().replaceAll(',', '.');
                  final parsed = double.tryParse(normalized);
                  if (parsed == null || parsed <= 0) return 'Preço inválido';
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              final normalized = priceCtrl.text.trim().replaceAll(',', '.');
              final priceCents = (double.parse(normalized) * 100).round();
              context.read<CatalogBloc>().add(
                    CatalogProductAdded(
                      name: nameCtrl.text.trim(),
                      priceCents: priceCents,
                    ),
                  );
              Navigator.pop(ctx);
            },
            child: const Text('Adicionar'),
          ),
        ],
      ),
    );
  }
}
