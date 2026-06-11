import 'package:flutter/material.dart';
import '../../core/formatters.dart';
import '../../domain/entities/product.dart';

class ProductCard extends StatelessWidget {
  final Product product;
  final int quantityInCart;
  final VoidCallback onAdd;
  final VoidCallback onRemove;
  final VoidCallback onDelete;

  const ProductCard({
    super.key,
    required this.product,
    required this.quantityInCart,
    required this.onAdd,
    required this.onRemove,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      elevation: 2,
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 32, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    product.name,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  formatCents(product.priceCents),
                  style: TextStyle(color: colors.primary, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                quantityInCart == 0
                    ? SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: onAdd,
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('Adicionar'),
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton.filled(
                            onPressed: onRemove,
                            icon: const Icon(Icons.remove, size: 16),
                            style: IconButton.styleFrom(
                              backgroundColor: colors.errorContainer,
                              foregroundColor: colors.onErrorContainer,
                            ),
                          ),
                          Text(
                            '$quantityInCart',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          IconButton.filled(
                            onPressed: onAdd,
                            icon: const Icon(Icons.add, size: 16),
                          ),
                        ],
                      ),
              ],
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: IconButton(
              icon: Icon(Icons.delete_outline, size: 18, color: colors.error),
              onPressed: onDelete,
              tooltip: 'Remover produto',
            ),
          ),
        ],
      ),
    );
  }
}
