import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import 'app.dart';
import 'core/app_theme.dart';
import 'data/finance_database.dart';
import 'state/finance_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 打开本地数据库（首次启动自动建表并写入默认分类）。
  final database = await FinanceDatabase.open(databaseFactory);
  final store = FinanceStore(
    transactions: TransactionRepository(database.db),
    categories: CategoryRepository(database.db),
  )..load();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<FinanceStore>.value(value: store),
      ],
      child: const FinanceApp(),
    ),
  );
}

/// 应用根组件：Material 3 主题 + 中文本地化 + 导航外壳。
class FinanceApp extends StatelessWidget {
  const FinanceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '记账',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: const Locale('zh'),
      supportedLocales: const [Locale('zh'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
      ],
      home: const RootShell(),
    );
  }
}
