import 'package:flutter/foundation.dart' hide Category;

import '../data/finance_database.dart';
import '../data/models.dart';
import '../services/statistics_service.dart';

/// 全局唯一的数据 Store（ChangeNotifier + provider）。
///
/// - 持有全部交易与分类的内存快照，作为唯一事实来源；
/// - 任何增删改都通过 Repository 落库后重新加载快照并通知监听者，
///   因此 Dashboard / Statistics 的统计天然与数据保持同步；
/// - 统计计算委托给纯函数 [StatisticsService]，Store 只负责编排。
class FinanceStore extends ChangeNotifier {
  FinanceStore({
    required TransactionRepository transactions,
    required CategoryRepository categories,
  })  : _transactionRepo = transactions,
        _categoryRepo = categories;

  final TransactionRepository _transactionRepo;
  final CategoryRepository _categoryRepo;

  bool _loading = false;
  String? _error;
  List<TransactionEntry> _transactions = const [];
  List<Category> _categories = const [];

  bool get isLoading => _loading;
  String? get error => _error;
  List<TransactionEntry> get transactions => _transactions;
  List<Category> get categories => _categories;

  Map<int, Category> get categoryById => {
        for (final c in _categories)
          if (c.id != null) c.id!: c,
      };

  /// 初始加载。失败时记录错误，UI 展示错误态并允许重试。
  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      await _reload();
    } catch (e) {
      _error = '数据加载失败：$e';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> _reload() async {
    final results = await Future.wait([
      _transactionRepo.findAll(),
      _categoryRepo.findAll(),
    ]);
    _transactions = results[0] as List<TransactionEntry>;
    _categories = results[1] as List<Category>;
  }

  // ---------- 统计（全部委托纯函数服务） ----------

  int get totalBalanceCents =>
      StatisticsService.totalBalanceCents(_transactions);

  MonthlySummary monthSummary(int year, int month) =>
      StatisticsService.summarize(_transactions, year: year, month: month);

  List<MonthlySummary> lastNMonths(DateTime anchor, {int n = 6}) =>
      StatisticsService.lastNMonths(_transactions, anchor, n: n);

  List<CategorySlice> expenseBreakdown(int year, int month) =>
      StatisticsService.expenseByCategory(
        _transactions,
        categoryById,
        year: year,
        month: month,
      );

  /// 最近 [count] 笔交易（列表已按日期倒序）。
  List<TransactionEntry> recent({int count = 5}) =>
      _transactions.take(count).toList();

  // ---------- 交易 CRUD ----------

  Future<void> addTransaction({
    required int amountCents,
    required TransactionType type,
    required int categoryId,
    required DateTime date,
    String? note,
  }) async {
    _assertCategoryMatches(type, categoryId);
    await _transactionRepo.insert(TransactionEntry(
      amountCents: amountCents,
      type: type,
      categoryId: categoryId,
      date: DateTime(date.year, date.month, date.day),
      note: _normalizeNote(note),
      createdAt: DateTime.now().millisecondsSinceEpoch,
    ));
    await _afterMutation();
  }

  Future<void> updateTransaction(TransactionEntry entry) async {
    _assertCategoryMatches(entry.type, entry.categoryId);
    await _transactionRepo.update(entry.copyWith(
      amountCents: entry.amountCents,
      date: DateTime(entry.date.year, entry.date.month, entry.date.day),
      note: _normalizeNote(entry.note),
    ));
    await _afterMutation();
  }

  Future<void> deleteTransaction(int id) async {
    await _transactionRepo.delete(id);
    await _afterMutation();
  }

  // ---------- 分类 CRUD ----------

  Future<void> addCategory(String name, TransactionType type) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ArgumentError('分类名称不能为空');
    final exists = _categories.any((c) => c.name == trimmed && c.type == type);
    if (exists) throw ArgumentError('同类型下已存在同名分类');
    await _categoryRepo.insert(trimmed, type);
    await _afterMutation();
  }

  Future<void> renameCategory(int id, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ArgumentError('分类名称不能为空');
    await _categoryRepo.rename(id, trimmed);
    await _afterMutation();
  }

  /// 删除分类；被交易使用时事务内迁移到兜底分类。
  Future<CategoryDeleteResult> deleteCategory(int id) async {
    final outcome = await _categoryRepo.delete(id);
    await _afterMutation();
    return outcome.result;
  }

  /// 某分类当前被多少笔交易使用（UI 删除确认时使用）。
  int usageCountOf(int categoryId) =>
      _transactions.where((t) => t.categoryId == categoryId).length;

  List<Category> categoriesOfType(TransactionType type) =>
      _categories.where((c) => c.type == type).toList();

  // ---------- 内部 ----------

  void _assertCategoryMatches(TransactionType type, int categoryId) {
    final category = categoryById[categoryId];
    if (category == null) throw ArgumentError('分类不存在: $categoryId');
    if (category.type != type) {
      throw ArgumentError('交易类型与分类类型不一致');
    }
  }

  String? _normalizeNote(String? note) {
    final trimmed = note?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  Future<void> _afterMutation() async {
    await _reload();
    notifyListeners();
  }
}
