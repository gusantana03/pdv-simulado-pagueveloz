import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/cart_item.dart';
import 'cart_event.dart';
import 'cart_state.dart';

// Gerencia os itens e o desconto do carrinho em memória.
// Não persiste no banco — o carrinho só vai para o banco quando
// PlaceOrderUseCase cria um Order a partir dele.
class CartBloc extends Bloc<CartEvent, CartState> {
  CartBloc() : super(const CartState()) {
    on<CartItemAdded>(_onItemAdded);
    on<CartItemRemoved>(_onItemRemoved);
    on<CartDiscountApplied>(_onDiscountApplied);
    on<CartCleared>(_onCleared);
  }

  void _onItemAdded(CartItemAdded event, Emitter<CartState> emit) {
    final index = state.items.indexWhere((i) => i.product.id == event.product.id);
    final updated = [...state.items];

    if (index >= 0) {
      updated[index] = updated[index].copyWith(quantity: updated[index].quantity + 1);
    } else {
      updated.add(CartItem(product: event.product, quantity: 1));
    }

    emit(state.copyWith(items: updated));
  }

  void _onItemRemoved(CartItemRemoved event, Emitter<CartState> emit) {
    final index = state.items.indexWhere((i) => i.product.id == event.productId);
    if (index < 0) return;

    final updated = [...state.items];
    if (updated[index].quantity > 1) {
      updated[index] = updated[index].copyWith(quantity: updated[index].quantity - 1);
    } else {
      updated.removeAt(index);
    }

    emit(state.copyWith(items: updated));
  }

  void _onDiscountApplied(CartDiscountApplied event, Emitter<CartState> emit) {
    emit(state.copyWith(discountCents: event.discountCents));
  }

  void _onCleared(CartCleared event, Emitter<CartState> emit) {
    emit(const CartState());
  }
}
