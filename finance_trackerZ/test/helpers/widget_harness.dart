import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import 'package:finance_tracker/state/finance_store.dart';
import 'test_helpers.dart';

/// 将页面包裹在 Provider + MaterialApp 中，供 widget 测试使用。
Widget wrapWithStore(Widget page, FinanceStore store) {
  return MultiProvider(
    providers: <SingleChildWidget>[
      ChangeNotifierProvider<FinanceStore>.value(value: store),
    ],
    child: MaterialApp(home: page),
  );
}

/// 在 runAsync 中构建已完成初始加载的 Store（真实 DB I/O）。
/// 同时将测试视口调大，避免内容落在屏幕外导致 finder 失败。
Future<FinanceStore> setupStore(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1200, 2600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  late FinanceStore store;
  await tester.runAsync(() async {
    store = await buildLoadedStore();
  });
  return store;
}

/// 在 runAsync 中执行种子数据写入（真实 DB I/O）。
Future<void> seedAsync(
  WidgetTester tester,
  Future<void> Function(FinanceStore store) fn, {
  required FinanceStore store,
}) {
  return tester.runAsync(() => fn(store));
}

/// UI 触发真实异步写库后，等待写库完成并让 UI 重建，保证断言确定性。
Future<void> settleAfterMutation(WidgetTester tester) async {
  await tester
      .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
  await tester.pumpAndSettle();
}
