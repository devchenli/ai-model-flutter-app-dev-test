import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/date_utils.dart';
import '../../core/money.dart';
import '../../data/models.dart';
import '../../state/finance_store.dart';

/// 新增 / 编辑交易的表单页。
///
/// [initial] 为 null 时表示新增，否则为编辑。
/// 保存成功 pop(true)，取消 pop(false)，便于列表页刷新或提示。
class TransactionFormPage extends StatefulWidget {
  const TransactionFormPage({super.key, this.initial});

  final TransactionEntry? initial;

  bool get isEditing => initial != null;

  @override
  State<TransactionFormPage> createState() => _TransactionFormPageState();
}

class _TransactionFormPageState extends State<TransactionFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  late TransactionType _type;
  int? _categoryId;
  late DateTime _date;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _type = initial?.type ?? TransactionType.expense;
    _categoryId = initial?.categoryId;
    _date = initial != null ? initial.date : DateTime.now();
    _amountController.text = initial != null
        ? Money.format(initial.amountCents).replaceAll(',', '')
        : '';
    _noteController.text = initial?.note ?? '';
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5, 12, 31),
      helpText: '选择日期',
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final cents = Money.tryParseCents(_amountController.text);
    if (cents == null || cents <= 0) {
      _showAmountError('请输入大于 0 的有效金额');
      return;
    }
    if (_categoryId == null) {
      _showAmountError('请选择分类');
      return;
    }

    setState(() => _saving = true);
    final store = context.read<FinanceStore>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      if (widget.isEditing) {
        await store.updateTransaction(widget.initial!.copyWith(
          amountCents: cents,
          type: _type,
          categoryId: _categoryId!,
          date: _date,
          note: _noteController.text,
        ));
      } else {
        await store.addTransaction(
          amountCents: cents,
          type: _type,
          categoryId: _categoryId!,
          date: _date,
          note: _noteController.text,
        );
      }
      messenger.showSnackBar(SnackBar(
        content: Text(widget.isEditing ? '交易已更新' : '交易已保存'),
      ));
      navigator.pop(true);
    } catch (e) {
      setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text('保存失败：$e')));
    }
  }

  void _showAmountError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final categories = context.watch<FinanceStore>().categoriesOfType(_type);
    // 切换类型后若当前分类不匹配，自动重置。
    if (_categoryId != null &&
        categories.any((c) => c.id == _categoryId) == false) {
      _categoryId = null;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? '编辑交易' : '新增交易'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(AppTheme.spacingM),
            children: [
              SegmentedButton<TransactionType>(
                segments: const [
                  ButtonSegment(
                    value: TransactionType.expense,
                    label: Text('支出'),
                    icon: Icon(Icons.remove_circle_outline),
                  ),
                  ButtonSegment(
                    value: TransactionType.income,
                    label: Text('收入'),
                    icon: Icon(Icons.add_circle_outline),
                  ),
                ],
                selected: {_type},
                showSelectedIcon: false,
                onSelectionChanged: (selection) {
                  setState(() {
                    _type = selection.first;
                    _categoryId = null;
                  });
                },
              ),
              const SizedBox(height: AppTheme.spacingL),
              TextFormField(
                controller: _amountController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                style:
                    const TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
                decoration: const InputDecoration(
                  labelText: '金额',
                  hintText: '0.00',
                  prefixText: '¥ ',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return '请输入金额';
                  }
                  if (!Money.isValidPositiveAmount(value)) {
                    return '金额必须大于 0，且最多两位小数';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppTheme.spacingM),
              DropdownButtonFormField<int>(
                initialValue: _categoryId,
                decoration: const InputDecoration(labelText: '分类'),
                items: [
                  for (final c in categories)
                    DropdownMenuItem(value: c.id, child: Text(c.name)),
                ],
                hint: const Text('请选择分类'),
                onChanged: (value) => setState(() => _categoryId = value),
                validator: (value) => value == null ? '请选择分类' : null,
              ),
              const SizedBox(height: AppTheme.spacingM),
              ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: AppTheme.spacingM),
                leading: const Icon(Icons.calendar_today),
                title: const Text('日期'),
                subtitle: Text(DateUtilsX.formatDate(_date)),
                trailing: const Icon(Icons.chevron_right),
                onTap: _pickDate,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusButton),
                ),
                tileColor: Colors.white,
              ),
              const SizedBox(height: AppTheme.spacingM),
              TextFormField(
                controller: _noteController,
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: '备注（可选）',
                  hintText: '例如：午餐、房租……',
                ),
              ),
              const SizedBox(height: AppTheme.spacingM),
              FilledButton(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: Text(_saving ? '保存中…' : '保存'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
