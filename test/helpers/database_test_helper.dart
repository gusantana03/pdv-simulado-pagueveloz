import 'package:pdv_simulado/data/database/database_helper.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<Database> openTestDatabase() async {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
  await _createSchema(db);
  return db;
}

/// Encapsula um Database em memória já aberto para uso nos repositórios de teste.
class TestDatabaseHelper extends DatabaseHelper {
  final Database _db;
  TestDatabaseHelper(this._db);

  @override
  Future<Database> get database async => _db;
}

Future<void> _createSchema(Database db) async {
  await db.execute('''
    CREATE TABLE products (
      id          TEXT PRIMARY KEY,
      name        TEXT NOT NULL,
      price_cents INTEGER NOT NULL
    )
  ''');
  await db.execute('''
    CREATE TABLE orders (
      id                 TEXT PRIMARY KEY,
      subtotal_cents     INTEGER NOT NULL,
      service_fee_cents  INTEGER NOT NULL,
      discount_cents     INTEGER NOT NULL,
      total_cents        INTEGER NOT NULL,
      status             TEXT NOT NULL,
      payment_method     TEXT,
      payment_auth_code  TEXT,
      created_at         TEXT NOT NULL,
      refund_auth_code   TEXT,
      refunded_at        TEXT
    )
  ''');
  await db.execute('''
    CREATE TABLE cart_items (
      order_id   TEXT NOT NULL,
      product_id TEXT NOT NULL,
      quantity   INTEGER NOT NULL,
      PRIMARY KEY (order_id, product_id),
      FOREIGN KEY (order_id)   REFERENCES orders(id),
      FOREIGN KEY (product_id) REFERENCES products(id)
    )
  ''');
  await db.execute('''
    CREATE TABLE sync_tasks (
      id              TEXT PRIMARY KEY,
      order_id        TEXT NOT NULL,
      status          TEXT NOT NULL,
      attempt         INTEGER NOT NULL,
      last_attempt_at TEXT NOT NULL,
      FOREIGN KEY (order_id) REFERENCES orders(id)
    )
  ''');
}
