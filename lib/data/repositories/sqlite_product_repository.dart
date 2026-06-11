import '../../domain/entities/product.dart';
import '../../domain/repositories/product_repository.dart';
import '../daos/product_dao.dart';
import '../database/database_helper.dart';

// Implementação concreta do ProductRepository usando SQLite.
// Faz a ponte entre o contrato definido no domínio e o ProductDao.
class SqliteProductRepository implements ProductRepository {
  final DatabaseHelper _helper;
  SqliteProductRepository(this._helper);

  // Getter que obtém a conexão do banco e cria o DAO a cada chamada.
  // O DatabaseHelper sempre retorna a mesma conexão já aberta.
  Future<ProductDao> get _dao async =>
      ProductDao(await _helper.database);

  @override
  Future<List<Product>> getAll() async => (await _dao).getAll();

  @override
  Future<Product?> getById(String id) async => (await _dao).getById(id);

  @override
  Future<void> save(Product product) async => (await _dao).insert(product);

  @override
  Future<void> delete(String id) async => (await _dao).delete(id);
}
