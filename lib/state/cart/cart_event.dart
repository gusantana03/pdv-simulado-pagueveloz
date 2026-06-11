import '../../domain/entities/product.dart';

abstract class CartEvent {}

class CartItemAdded extends CartEvent {
  final Product product;
  CartItemAdded(this.product);
}

// productId em vez de Product evita re-instanciar o objeto.
class CartItemRemoved extends CartEvent {
  final String productId;
  CartItemRemoved(this.productId);
}

class CartDiscountApplied extends CartEvent {
  final int discountCents;
  CartDiscountApplied(this.discountCents);
}

class CartCleared extends CartEvent {}
