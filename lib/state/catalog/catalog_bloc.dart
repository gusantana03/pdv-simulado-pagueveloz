import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/product_repository.dart';
import 'catalog_event.dart';
import 'catalog_state.dart';

// Gerencia o estado do catálogo de produtos.
// Recebe eventos da UI, consulta o repositório e emite novos estados.
class CatalogBloc extends Bloc<CatalogEvent, CatalogState> {
  final ProductRepository _products;

  CatalogBloc(this._products) : super(CatalogInitial()) {
    on<CatalogStarted>(_onStarted);
    on<CatalogProductAdded>(_onProductAdded);
    on<CatalogProductDeleted>(_onProductDeleted);
  }

  Future<void> _onStarted(CatalogStarted event, Emitter<CatalogState> emit) async {
    emit(CatalogLoading());
    try {
      final products = await _products.getAll();
      emit(CatalogReady(products));
    } catch (e) {
      emit(CatalogError(e.toString()));
    }
  }

  // Adiciona à lista em memória sem recarregar todos os produtos do banco.
  Future<void> _onProductAdded(
    CatalogProductAdded event,
    Emitter<CatalogState> emit,
  ) async {
    if (state is! CatalogReady) return;
    final product = Product(
      id: const Uuid().v4(),
      name: event.name,
      priceCents: event.priceCents,
    );
    await _products.save(product);
    final updated = [...(state as CatalogReady).products, product];
    emit(CatalogReady(updated));
  }

  Future<void> _onProductDeleted(
    CatalogProductDeleted event,
    Emitter<CatalogState> emit,
  ) async {
    if (state is! CatalogReady) return;
    await _products.delete(event.productId);
    final updated = (state as CatalogReady)
        .products
        .where((p) => p.id != event.productId)
        .toList();
    emit(CatalogReady(updated));
  }
}
