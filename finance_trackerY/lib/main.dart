import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'app.dart';
import 'data/db/app_database.dart';
import 'data/repositories/repositories.dart';
import 'state/category_store.dart';
import 'state/transaction_store.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FinanceAppBootstrap());
}

/// Opens the local database and starts the app. Shows a loading screen
/// while initializing and an error screen (with retry) if the database
/// cannot be opened.
class FinanceAppBootstrap extends StatefulWidget {
  const FinanceAppBootstrap({super.key});

  @override
  State<FinanceAppBootstrap> createState() => _FinanceAppBootstrapState();
}

class _FinanceAppBootstrapState extends State<FinanceAppBootstrap> {
  late Future<FinanceApp> _appFuture;

  @override
  void initState() {
    super.initState();
    _appFuture = _bootstrap();
  }

  Future<FinanceApp> _bootstrap() async {
    try {
      final dbPath = p.join(await getDatabasesPath(), 'finance_tracker.db');
      final db = await AppDatabase.open(dbPath);
      final TransactionRepository transactions =
          SqliteTransactionRepository(db);
      final CategoryRepository categories = SqliteCategoryRepository(db);
      final transactionStore = TransactionStore(transactions);
      return FinanceApp(
        transactionStore: transactionStore,
        categoryStore: CategoryStore(
          categories,
          transactions,
          onTransactionsChanged: transactionStore.refresh,
        ),
      );
    } catch (e) {
      throw StateError('Could not initialize the local database: $e');
    }
  }

  void _retry() {
    setState(() => _appFuture = _bootstrap());
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<FinanceApp>(
      future: _appFuture,
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return snapshot.data!;
        }
        if (snapshot.hasError) {
          return MaterialApp(
            title: 'Finance Tracker',
            home: Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.storage,
                        size: 48,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        '${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _retry,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }
        return const MaterialApp(
          title: 'Finance Tracker',
          home: Scaffold(
            body: Center(child: CircularProgressIndicator()),
          ),
        );
      },
    );
  }
}