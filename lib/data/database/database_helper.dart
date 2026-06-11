import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  static const _dbName = 'pdv.db';
  static const _dbVersion = 2;

  // Conexão estática reutilizada durante toda a sessão do app.
  // Static garante que existe apenas uma instância, mesmo que
  // DatabaseHelper seja instanciado mais de uma vez.
  static Database? _database;

  // Getter que retorna a conexão existente ou abre uma nova na primeira chamada.
  // O operador ??= atribui apenas se o valor for null.
  Future<Database> get database async {
    _database ??= await _init();
    return _database!;
  }

  Future<Database> _init() async {
    final path = join(await getDatabasesPath(), _dbName);
    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE products (
        id          TEXT PRIMARY KEY,
        name        TEXT NOT NULL,
        price_cents INTEGER NOT NULL
      )
    ''');

    // Tabela de pedidos. Valores monetários armazenados em centavos (INTEGER)
    // para evitar imprecisões de ponto flutuante.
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

    // Tabela de itens do carrinho vinculados a um pedido.
    // Chave primária composta: um produto não pode aparecer duas vezes
    // no mesmo pedido — a quantidade é ajustada na mesma linha.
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

    // Tabela de tarefas de sincronização para reprocessamento de pagamentos pendentes.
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

    // Popula o catálogo com os produtos iniciais do arquivo seed.json.
    await _seedProducts(db);
  }

  // Aplica migrações incrementais para usuários que já tinham o banco instalado.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE orders ADD COLUMN refund_auth_code TEXT');
      await db.execute('ALTER TABLE orders ADD COLUMN refunded_at TEXT');
    }
  }

  // Lê o arquivo assets/seed.json e insere os produtos no banco em lote.
  // batch() agrupa todas as inserções em uma única operação, mais eficiente
  // do que inserir um produto por vez.
  Future<void> _seedProducts(Database db) async {
    final raw = await rootBundle.loadString('assets/seed.json');
    final List<dynamic> items = jsonDecode(raw);
    final batch = db.batch();
    for (final item in items) {
      batch.insert('products', {
        'id': item['id'],
        'name': item['name'],
        'price_cents': item['price_cents'],
      });
    }
    await batch.commit(noResult: true);
  }
}
