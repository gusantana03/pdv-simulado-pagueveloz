import 'package:equatable/equatable.dart';
import '../../domain/entities/order.dart';

abstract class OrderState extends Equatable {
  const OrderState();
  @override
  List<Object?> get props => [];
}

class OrderInitial extends OrderState {}

class OrderProcessing extends OrderState {}

class OrderPaid extends OrderState {
  final Order order;
  const OrderPaid(this.order);
  @override
  List<Object?> get props => [order];
}

class OrderDeclined extends OrderState {
  final Order order;
  const OrderDeclined(this.order);
  @override
  List<Object?> get props => [order];
}

class OrderPending extends OrderState {
  final Order order;
  const OrderPending(this.order);
  @override
  List<Object?> get props => [order];
}

class OrderError extends OrderState {
  final String message;
  const OrderError(this.message);
  @override
  List<Object?> get props => [message];
}
