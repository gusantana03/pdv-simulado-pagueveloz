import '../../domain/entities/order.dart';

abstract class RefundEvent {}

class RefundStarted extends RefundEvent {
  final Order order;
  RefundStarted(this.order);
}
