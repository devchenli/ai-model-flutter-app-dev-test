import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/finance_database.dart';
import 'data/sqlite_category_repository.dart';
import 'data/sqlite_transaction_repository.dart';
import 'state/finance_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final database = await FinanceDatabase.open();
  final store = FinanceStore(
    transactionRepository: SqliteTransactionRepository(database),
    categoryRepository: SqliteCategoryRepository(database),
  );
  runApp(FinanceApp(store: store));
  // Kick off the initial load after the first frame so errors surface in UI.
  store.load();
}
