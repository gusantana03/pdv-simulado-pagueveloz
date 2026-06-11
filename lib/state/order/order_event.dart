import '../../domain/entities/cart_item.dart';

abstract class OrderEvent {}

class OrderPaymentRequested extends OrderEvent {
  final List<CartItem> items;
  final int discountCents;
  final String? forceOutcome;

  OrderPaymentRequested({
    required this.items,
    this.discountCents = 0,
    this.forceOutcome,
  });
}
