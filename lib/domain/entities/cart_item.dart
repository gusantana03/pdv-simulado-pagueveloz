import 'package:equatable/equatable.dart';
import 'product.dart';

// Representa um produto e sua quantidade dentro de um carrinho ou pedido.
// Não é persistido diretamente — o OrderDao salva seus dados em cart_items.
class CartItem extends Equatable {
  final Product product;
  final int quantity;

  const CartItem({required this.product, required this.quantity});

  // Subtotal calculado em tempo real: preço unitário × quantidade.
  // Não é armazenado no banco para evitar inconsistências caso o preço mude.
  int get subtotalCents => product.priceCents * quantity;

  CartItem copyWith({int? quantity}) => CartItem(
        product: product,
        quantity: quantity ?? this.quantity,
      );

  @override
  List<Object?> get props => [product, quantity];
}
