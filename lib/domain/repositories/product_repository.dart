import '../entities/product.dart';

// Contrato que define as operações disponíveis sobre produtos.
// BLoCs e casos de uso dependem apenas desta interface —
// nunca da implementação concreta SqliteProductRepository.
// Isso permite trocar o banco de dados sem alterar a lógica da aplicação.
abstract class ProductRepository {
  Future<List<Product>> getAll();
  Future<Product?> getById(String id);
  Future<void> save(Product product);
  Future<void> delete(String id);
}
