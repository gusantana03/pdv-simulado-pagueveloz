import 'package:equatable/equatable.dart';
import '../../domain/entities/product.dart';

// Equatable evita reconstruções desnecessárias: dois estados iguais não disparam rebuild.
abstract class CatalogState extends Equatable {
  const CatalogState();
  @override
  List<Object?> get props => [];
}

class CatalogInitial extends CatalogState {}

class CatalogLoading extends CatalogState {}

class CatalogReady extends CatalogState {
  final List<Product> products;
  const CatalogReady(this.products);
  @override
  List<Object?> get props => [products];
}

class CatalogError extends CatalogState {
  final String message;
  const CatalogError(this.message);
  @override
  List<Object?> get props => [message];
}
