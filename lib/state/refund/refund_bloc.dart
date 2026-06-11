import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/request_refund_usecase.dart';
import '../../platform/models/refund_result.dart';
import 'refund_event.dart';
import 'refund_state.dart';

// Gerencia o ciclo de vida de uma solicitação de estorno.
// Criado localmente no dialog de processamento — descartado ao fechar.
class RefundBloc extends Bloc<RefundEvent, RefundState> {
  final RequestRefundUseCase _requestRefund;

  RefundBloc(this._requestRefund) : super(RefundInitial()) {
    on<RefundStarted>(_onStarted);
  }

  Future<void> _onStarted(RefundStarted event, Emitter<RefundState> emit) async {
    emit(RefundProcessing());
    try {
      final result = await _requestRefund(event.order);
      switch (result.status) {
        case RefundStatus.approved:
          final refunded = event.order.copyWith(
            refundAuthCode: result.refundAuthCode,
          );
          emit(RefundApproved(refunded));
          break;
        case RefundStatus.declined:
          emit(RefundDeclined(result.message ?? 'Estorno recusado pelo emissor.'));
          break;
        case RefundStatus.error:
          emit(RefundError(result.message ?? 'Erro ao comunicar com o terminal.'));
          break;
      }
    } catch (e) {
      emit(RefundError(e.toString()));
    }
  }
}
