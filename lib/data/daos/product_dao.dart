import 'package:sqflite/sqflite.dart';
import '../../domain/entities/product.dart';

class ProductDao {
  final Database db;
  ProductDao(this.db);

  Future<List<Product>> getAll() async {
    final rows = await db.query('products');
    return rows.map(Product.fromMap).toList();
  }

  Future<Product?> getById(String id) async {
    final rows = await db.query('products', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return Product.fromMap(rows.first);
  }

  // Insere ou substitui um produto.
  // ConflictAlgorithm.replace evita erro caso o produto já exista —
  // útil para re-executar o seed sem apagar o banco manualmente.
  Future<void> insert(Product product) async {
    await db.insert('products', product.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> delete(String id) async {
    await db.delete('products', where: 'id = ?', whereArgs: [id]);
  }
}
