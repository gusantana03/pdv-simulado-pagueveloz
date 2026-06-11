import 'package:equatable/equatable.dart';
import '../../domain/entities/cart_item.dart';

// Estado único do carrinho — diferente do catálogo, não tem estados de loading/error
// porque todas as operações do carrinho são síncronas e em memória.
class CartState extends Equatable {
  final List<CartItem> items;
  final int discountCents;

  const CartState({this.items = const [], this.discountCents = 0});

  // Getters calculados a partir dos itens — nunca armazenados como campos.
  // round() garante centavos inteiros mesmo com a multiplicação por 0.10.
  int get subtotalCents => items.fold(0, (sum, i) => sum + i.subtotalCents);
  int get serviceFeeCents => (subtotalCents * 0.10).round();
  int get totalCents => subtotalCents + serviceFeeCents - discountCents;
  int get itemCount => items.fold(0, (sum, i) => sum + i.quantity);
  bool get isEmpty => items.isEmpty;

  // Cria uma cópia do estado substituindo apenas os campos fornecidos.
  // Padrão necessário porque o Dart não tem objetos mutáveis no BLoC.
  CartState copyWith({List<CartItem>? items, int? discountCents}) => CartState(
        items: items ?? this.items,
        discountCents: discountCents ?? this.discountCents,
      );

  @override
  List<Object?> get props => [items, discountCents];
}
