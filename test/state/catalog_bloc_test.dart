import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pdv_simulado/domain/entities/product.dart';
import 'package:pdv_simulado/domain/repositories/product_repository.dart';
import 'package:pdv_simulado/state/catalog/catalog_bloc.dart';
import 'package:pdv_simulado/state/catalog/catalog_event.dart';
import 'package:pdv_simulado/state/catalog/catalog_state.dart';

class MockProductRepository extends Mock implements ProductRepository {}

void main() {
  late MockProductRepository repo;

  const p1 = Product(id: 'p1', name: 'Café', priceCents: 500);
  const p2 = Product(id: 'p2', name: 'Sanduíche', priceCents: 1200);

  setUpAll(() {
    registerFallbackValue(p1);
  });

  setUp(() => repo = MockProductRepository());

  group('CatalogBloc', () {
    blocTest<CatalogBloc, CatalogState>(
      'CatalogStarted emits Loading then Ready with products',
      build: () {
        when(() => repo.getAll()).thenAnswer((_) async => [p1, p2]);
        return CatalogBloc(repo);
      },
      act: (b) => b.add(CatalogStarted()),
      expect: () => [
        isA<CatalogLoading>(),
        isA<CatalogReady>().having((s) => s.products, 'products', [p1, p2]),
      ],
    );

    blocTest<CatalogBloc, CatalogState>(
      'CatalogStarted emits CatalogError when repository throws',
      build: () {
        when(() => repo.getAll()).thenThrow(Exception('db error'));
        return CatalogBloc(repo);
      },
      act: (b) => b.add(CatalogStarted()),
      expect: () => [isA<CatalogLoading>(), isA<CatalogError>()],
    );

    blocTest<CatalogBloc, CatalogState>(
      'CatalogProductAdded saves and appends the new product',
      build: () {
        when(() => repo.save(any())).thenAnswer((_) async {});
        return CatalogBloc(repo);
      },
      seed: () => const CatalogReady([p1]),
      act: (b) => b.add(CatalogProductAdded(name: 'Suco', priceCents: 800)),
      expect: () => [
        isA<CatalogReady>().having((s) => s.products.length, 'count', 2),
      ],
    );

    blocTest<CatalogBloc, CatalogState>(
      'CatalogProductAdded does nothing when not in Ready state',
      build: () => CatalogBloc(repo),
      act: (b) => b.add(CatalogProductAdded(name: 'X', priceCents: 100)),
      expect: () => [],
    );

    blocTest<CatalogBloc, CatalogState>(
      'CatalogProductDeleted removes the product from the list',
      build: () {
        when(() => repo.delete(any())).thenAnswer((_) async {});
        return CatalogBloc(repo);
      },
      seed: () => const CatalogReady([p1, p2]),
      act: (b) => b.add(CatalogProductDeleted(p1.id)),
      expect: () => [
        isA<CatalogReady>().having((s) => s.products, 'products', [p2]),
      ],
    );

    blocTest<CatalogBloc, CatalogState>(
      'CatalogProductDeleted does nothing when not in Ready state',
      build: () => CatalogBloc(repo),
      act: (b) => b.add(CatalogProductDeleted('p1')),
      expect: () => [],
    );
  });
}
