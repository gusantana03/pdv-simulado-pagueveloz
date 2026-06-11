import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pdv_simulado/domain/usecases/reprocess_pending_usecase.dart';
import 'package:pdv_simulado/state/sync/sync_bloc.dart';
import 'package:pdv_simulado/state/sync/sync_event.dart';
import 'package:pdv_simulado/state/sync/sync_state.dart';

class MockReprocessPendingUseCase extends Mock implements ReprocessPendingUseCase {}

void main() {
  late MockReprocessPendingUseCase mockReprocess;

  setUp(() => mockReprocess = MockReprocessPendingUseCase());

  group('SyncBloc', () {
    test('initial state is SyncIdle', () {
      final bloc = SyncBloc(mockReprocess);
      expect(bloc.state, isA<SyncIdle>());
      bloc.close();
    });

    blocTest<SyncBloc, SyncState>(
      'SyncStarted starts the timer without emitting states',
      build: () => SyncBloc(mockReprocess),
      act: (b) => b.add(SyncStarted()),
      expect: () => [],
    );

    blocTest<SyncBloc, SyncState>(
      'SyncRetryNow emits SyncProcessing then SyncCompleted with outcomes',
      build: () {
        when(() => mockReprocess(forceNow: any(named: 'forceNow')))
            .thenAnswer((_) async => ['Pedido ABC: APROVADO']);
        return SyncBloc(mockReprocess);
      },
      act: (b) => b.add(SyncRetryNow()),
      expect: () => [
        isA<SyncProcessing>(),
        isA<SyncCompleted>().having(
          (s) => s.outcomes,
          'outcomes',
          ['Pedido ABC: APROVADO'],
        ),
      ],
    );

    blocTest<SyncBloc, SyncState>(
      'SyncRetryNow completes with empty outcomes list',
      build: () {
        when(() => mockReprocess(forceNow: any(named: 'forceNow')))
            .thenAnswer((_) async => []);
        return SyncBloc(mockReprocess);
      },
      act: (b) => b.add(SyncRetryNow()),
      expect: () => [
        isA<SyncProcessing>(),
        isA<SyncCompleted>().having((s) => s.outcomes, 'outcomes', isEmpty),
      ],
    );

    blocTest<SyncBloc, SyncState>(
      'SyncRetryNow on exception emits SyncCompleted with error message',
      build: () {
        when(() => mockReprocess(forceNow: any(named: 'forceNow')))
            .thenThrow(Exception('network error'));
        return SyncBloc(mockReprocess);
      },
      act: (b) => b.add(SyncRetryNow()),
      expect: () => [
        isA<SyncProcessing>(),
        isA<SyncCompleted>()
            .having((s) => s.outcomes.first, 'error message', contains('Erro')),
      ],
    );
  });
}
