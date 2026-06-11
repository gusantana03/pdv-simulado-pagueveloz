import 'package:flutter_test/flutter_test.dart';
import 'package:pdv_simulado/data/repositories/sqlite_product_repository.dart';
import 'package:pdv_simulado/domain/entities/product.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/database_test_helper.dart';

void main() {
  late Database db;
  late SqliteProductRepository repo;

  const p1 = Product(id: 'prod-1', name: 'Café', priceCents: 500);
  const p2 = Product(id: 'prod-2', name: 'Sanduíche', priceCents: 1200);

  setUp(() async {
    db = await openTestDatabase();
    repo = SqliteProductRepository(TestDatabaseHelper(db));
  });

  tearDown(() async => db.close());

  group('SqliteProductRepository', () {
    test('getAll returns empty list when no products saved', () async {
      expect(await repo.getAll(), isEmpty);
    });

    test('save and getAll returns all saved products', () async {
      await repo.save(p1);
      await repo.save(p2);

      final all = await repo.getAll();

      expect(all.length, 2);
      expect(all.map((p) => p.id), containsAll([p1.id, p2.id]));
    });

    test('getById returns the product when found', () async {
      await repo.save(p1);

      final result = await repo.getById(p1.id);

      expect(result, isNotNull);
      expect(result!.id, p1.id);
      expect(result.name, p1.name);
      expect(result.priceCents, p1.priceCents);
    });

    test('getById returns null when product does not exist', () async {
      final result = await repo.getById('nonexistent');
      expect(result, isNull);
    });

    test('delete removes the product from the table', () async {
      await repo.save(p1);
      await repo.save(p2);

      await repo.delete(p1.id);

      final all = await repo.getAll();
      expect(all.length, 1);
      expect(all.first.id, p2.id);
    });
  });
}
