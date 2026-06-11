import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'data/database/database_helper.dart';
import 'data/repositories/sqlite_order_repository.dart';
import 'data/repositories/sqlite_product_repository.dart';
import 'data/repositories/sqlite_sync_task_repository.dart';
import 'domain/repositories/order_repository.dart';
import 'domain/repositories/product_repository.dart';
import 'domain/repositories/sync_task_repository.dart';
import 'domain/usecases/reprocess_pending_usecase.dart';
import 'platform/terminal_service.dart';
import 'presentation/screens/catalog_screen.dart';
import 'state/catalog/catalog_bloc.dart';
import 'state/catalog/catalog_event.dart';
import 'state/cart/cart_bloc.dart';
import 'state/dashboard/dashboard_bloc.dart';
import 'state/sync/sync_bloc.dart';
import 'state/sync/sync_event.dart';

void main() {
  // Garante que os bindings do Flutter estejam prontos antes de qualquer
  // chamada nativa (SQLite, Platform Channel, etc).
  WidgetsFlutterBinding.ensureInitialized();

  // Uma única conexão com o banco SQLite compartilhada por todos os repositórios.
  // Criar uma instância por repositório abriria conexões duplicadas.
  final db = DatabaseHelper();

  runApp(App(
    productRepo: SqliteProductRepository(db),
    orderRepo: SqliteOrderRepository(db),
    syncTaskRepo: SqliteSyncTaskRepository(db),
    terminal: TerminalServiceImpl(),
  ));
}

class App extends StatelessWidget {
  final ProductRepository productRepo;
  final OrderRepository orderRepo;
  final SyncTaskRepository syncTaskRepo;
  final TerminalService terminal;

  const App({
    super.key,
    required this.productRepo,
    required this.orderRepo,
    required this.syncTaskRepo,
    required this.terminal,
  });

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<ProductRepository>.value(value: productRepo),
        RepositoryProvider<OrderRepository>.value(value: orderRepo),
        RepositoryProvider<SyncTaskRepository>.value(value: syncTaskRepo),
        RepositoryProvider<TerminalService>.value(value: terminal),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (ctx) =>
                CatalogBloc(ctx.read<ProductRepository>())..add(CatalogStarted()),
          ),
          BlocProvider(create: (_) => CartBloc()),
          BlocProvider(
            create: (ctx) => DashboardBloc(
              ctx.read<OrderRepository>(),
              ctx.read<SyncTaskRepository>(),
            ),
          ),
          BlocProvider(
            create: (ctx) => SyncBloc(
              ReprocessPendingUseCase(
                ctx.read<OrderRepository>(),
                ctx.read<SyncTaskRepository>(),
                ctx.read<TerminalService>(),
              ),
            )..add(SyncStarted()),
          ),
        ],

        child: MaterialApp(
          title: 'PDV Simulado',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6750A4)),
            useMaterial3: true,
          ),
          home: const CatalogScreen(),
        ),
      ),
    );
  }
}
