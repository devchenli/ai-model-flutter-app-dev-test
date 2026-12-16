import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/finance_dates.dart';
import '../../core/money.dart';
import '../../models/category.dart';
import '../../models/transaction.dart';
import '../../models/transaction_type.dart';
import '../../state/finance_store.dart';
import '../theme.dart';

/// Bottom sheet used to add a new transaction or edit an existing one.
///
/// Pass [transaction] to edit; leave null to create.
class TransactionFormSheet extends StatefulWidget {
  const TransactionFormSheet({super.key, this.transaction});

  final Transaction? transaction;

  @override
  State<TransactionFormSheet> createState() => _TransactionFormSheetState();
}

class _TransactionFormSheetState extends State<TransactionFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  late TransactionType _type;
  int? _categoryId;
  late DateTime _date;
  bool _saving = false;

  bool get _isEditing => widget.transaction != null;

  @override
  void initState() {
    super.initState();
    final t = widget.transaction;
    _type = t?.type ?? TransactionType.expense;
    _categoryId = t?.categoryId;
    _date = t?.date ?? DateTime.now();
    if (t != null) {
      _amountController.text = (t.amountCents / 100.0)
          .toStringAsFixed(t.amountCents % 100 == 0 ? 0 : 2);
      _noteController.text = t.note;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  List<Category> get _categories {
    return context.read<FinanceStore>().categoriesOf(_type);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year - 10),
      lastDate: DateTime(now.year + 1, 12, 31),
      helpText: '选择日期',
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_categoryId == null) {
      _showError('请选择分类');
      return;
    }
    final store = context.read<FinanceStore>();
    int amountCents;
    try {
      amountCents = Money.parseToCents(_amountController.text);
    } on FormatException catch (e) {
      _showError(e.message);
      return;
    }
    setState(() => _saving = true);
    try {
      if (_isEditing) {
        await store.editTransaction(widget.transaction!.copyWith(
          amountCents: amountCents,
          type: _type,
          categoryId: _categoryId,
          date: _date,
          note: _noteController.text,
        ));
      } else {
        await store.addTransaction(
          amountCents: amountCents,
          type: _type,
          categoryId: _categoryId!,
          date: _date,
          note: _noteController.text,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        _showError('保存失败：$e');
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categories = _categories;
    // If the selected category no longer matches the type, drop it.
    if (_categoryId != null &&
        !categories.any((c) => c.id == _categoryId)) {
      _categoryId = null;
    }
    return Padding(
      padding: EdgeInsets.only(
        left: AppTheme.spacing,
        right: AppTheme.spacing,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppTheme.spacing,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isEditing ? '编辑交易' : '新增交易',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppTheme.spacing),
            SegmentedButton<TransactionType>(
              segments: const [
                ButtonSegment(
                  value: TransactionType.expense,
                  label: Text('支出'),
                  icon: Icon(Icons.arrow_upward),
                ),
                ButtonSegment(
                  value: TransactionType.income,
                  label: Text('收入'),
                  icon: Icon(Icons.arrow_downward),
                ),
              ],
              selected: {_type},
              onSelectionChanged: (selection) {
                setState(() {
                  _type = selection.first;
                  _categoryId = null;
                });
              },
            ),
            const SizedBox(height: AppTheme.spacing),
            TextFormField(
              controller: _amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              decoration: InputDecoration(
                labelText: '金额',
                prefixText: '¥ ',
                prefixStyle: TextStyle(
                  color: AppTheme.forType(_type),
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return '请输入金额';
                }
                try {
                  Money.parseToCents(value);
                  return null;
                } on FormatException catch (e) {
                  return e.message;
                }
              },
            ),
            const SizedBox(height: AppTheme.spacing),
            DropdownButtonFormField<int>(
              key: ValueKey('category-$_type-$_categoryId'),
              initialValue: _categoryId,
              decoration: const InputDecoration(labelText: '分类'),
              items: [
                for (final c in categories)
                  DropdownMenuItem(value: c.id, child: Text(c.name)),
              ],
              hint: categories.isEmpty
                  ? const Text('暂无该类型分类，请先在分类页添加')
                  : const Text('请选择分类'),
              validator: (value) =>
                  value == null ? '请选择分类' : null,
              onChanged: (value) => setState(() => _categoryId = value),
            ),
            const SizedBox(height: AppTheme.spacing),
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(12),
              child: InputDecorator(
                decoration: const InputDecoration(labelText: '日期'),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today, size: 18),
                    const SizedBox(width: 10),
                    Text(FinanceDates.toStorageString(_date)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppTheme.spacing),
            TextFormField(
              controller: _noteController,
              maxLength: 100,
              decoration: const InputDecoration(
                labelText: '备注（可选）',
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? '保存中…' : '保存'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
