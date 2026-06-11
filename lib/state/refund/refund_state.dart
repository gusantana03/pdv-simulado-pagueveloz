import '../../domain/entities/order.dart';

abstract class RefundState {}

class RefundInitial extends RefundState {}

class RefundProcessing extends RefundState {}

class RefundApproved extends RefundState {
  final Order order;
  RefundApproved(this.order);
}

// DECLINED: pedido permanece como PAID — operador pode tentar novamente.
class RefundDeclined extends RefundState {
  final String message;
  RefundDeclined(this.message);
}

class RefundError extends RefundState {
  final String message;
  RefundError(this.message);
}
