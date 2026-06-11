import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/enums/order_status.dart';
import '../../domain/usecases/place_order_usecase.dart';
import '../../domain/usecases/process_payment_usecase.dart';
import 'order_event.dart';
import 'order_state.dart';

// BLoC responsável pelo fluxo completo de um pagamento.
// Criado pela PaymentScreen e destruído quando ela fecha.
class OrderBloc extends Bloc<OrderEvent, OrderState> {
  final PlaceOrderUseCase _placeOrder;
  final ProcessPaymentUseCase _processPayment;

  OrderBloc(this._placeOrder, this._processPayment) : super(OrderInitial()) {
    on<OrderPaymentRequested>(_onPaymentRequested);
  }

  Future<void> _onPaymentRequested(
    OrderPaymentRequested event,
    Emitter<OrderState> emit,
  ) async {
    emit(OrderProcessing());
    try {
      final order = await _placeOrder(
        items: event.items,
        discountCents: event.discountCents,
      );
      final result = await _processPayment(order, forceOutcome: event.forceOutcome);
      switch (result.status) {
        case OrderStatus.paid:
          emit(OrderPaid(result));
        case OrderStatus.failed:
          emit(OrderDeclined(result));
        case OrderStatus.pending:
          emit(OrderPending(result));
        default:
          emit(const OrderError('Estado inesperado'));
      }
    } catch (e) {
      emit(OrderError(e.toString()));
    }
  }
}
