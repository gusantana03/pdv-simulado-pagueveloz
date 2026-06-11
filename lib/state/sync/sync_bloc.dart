import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/reprocess_pending_usecase.dart';
import 'sync_event.dart';
import 'sync_state.dart';

// Evento interno disparado pelo timer periódico — privado a esta biblioteca.
class _SyncTick extends SyncEvent {}

class SyncBloc extends Bloc<SyncEvent, SyncState> {
  final ReprocessPendingUseCase _reprocess;
  Timer? _timer;

  // Intervalo longo para não processar tarefas silenciosamente antes de o usuário
  // interagir com o botão "Reprocessar pendentes".
  static const _interval = Duration(seconds: 60);

  SyncBloc(this._reprocess) : super(SyncIdle()) {
    on<SyncStarted>(_onStarted);
    on<_SyncTick>(_onTick);
    on<SyncRetryNow>(_onManualRetry);
  }

  void _onStarted(SyncStarted event, Emitter<SyncState> emit) {
    _timer?.cancel();
    _timer = Timer.periodic(_interval, (_) => add(_SyncTick()));
  }

  Future<void> _onTick(_SyncTick event, Emitter<SyncState> emit) async {
    emit(SyncProcessing());
    try {
      await _reprocess();
    } catch (_) {}
    emit(SyncIdle());
  }

  Future<void> _onManualRetry(SyncRetryNow event, Emitter<SyncState> emit) async {
    emit(SyncProcessing());
    List<String> outcomes = [];
    try {
      outcomes = await _reprocess(forceNow: true);
    } catch (e, st) {
      debugPrint('[SyncBloc] _onManualRetry error: $e\n$st');
      outcomes = ['Erro ao reprocessar: $e'];
    }
    emit(SyncCompleted(outcomes));
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
