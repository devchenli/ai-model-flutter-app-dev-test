import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/money.dart';
import '../../data/models/transaction.dart';
import '../../state/category_store.dart';
import '../../state/transaction_store.dart';

/// Create/edit form for a transaction. Pushed as a full-screen route.
class TransactionFormPage extends StatefulWidget {
  const TransactionFormPage({super.key, this.existing});

  /// Non-null when editing an existing transaction.
  final Transaction? existing;

  @override
  State<TransactionFormPage> createState() => _TransactionFormPageState();
}

class _TransactionFormPageState extends State<TransactionFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late TransactionType _type;
  int? _categoryId;
  DateTime _date = DateTime.now();
  bool _saving = false;
  String? _saveError;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _amountController = TextEditingController(
      text: existing == null
          ? ''
          : (existing.amountCents / 100).toStringAsFixed(2),
    );
    _noteController = TextEditingController(text: existing?.note ?? '');
    _type = existing?.type ?? TransactionType.expense;
    _categoryId = existing?.categoryId;
    if (existing != null) {
      _date = existing.date;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  /// Parses and validates the amount; throws [FormatException] if invalid.
  static int _parseAmount(String input) {
    final cents = MoneyCents.parse(input);
    if (cents <= 0) {
      throw const FormatException('Amount must be greater than 0.');
    }
    return cents;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final categoryId = _categoryId;
    if (categoryId == null) {
      setState(() => _saveError = 'Please choose a category.');
      return;
    }
    final store = context.read<TransactionStore>();
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      final amountCents = _parseAmount(_amountController.text);
      final transaction = Transaction(
        id: widget.existing?.id,
        amountCents: amountCents,
        type: _type,
        categoryId: categoryId,
        date: DateTime(_date.year, _date.month, _date.day),
        note: _noteController.text.trim().isEmpty
            ? null
            : _noteController.text.trim(),
      );
      if (widget.existing == null) {
        await store.add(transaction);
      } else {
        await store.edit(transaction);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      setState(() {
        _saving = false;
        _saveError = 'Could not save: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = context
        .watch<CategoryStore>()
        .categoriesOfType(_type);
    final isEdit = widget.existing != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Transaction' : 'New Transaction'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(AppTheme.spacing),
            children: [
              SegmentedButton<TransactionType>(
                key: const Key('type-segment'),
                segments: const [
                  ButtonSegment(
                    value: TransactionType.expense,
                    icon: Icon(Icons.arrow_downward),
                    label: Text('Expense'),
                  ),
                  ButtonSegment(
                    value: TransactionType.income,
                    icon: Icon(Icons.arrow_upward),
                    label: Text('Income'),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (selection) {
                  setState(() {
                    _type = selection.first;
                    // Keep only a category that matches the new type.
                    final store = context.read<CategoryStore>();
                    final current = _categoryId == null
                        ? null
                        : store.categoryById(_categoryId!);
                    if (current != null && current.type != _type) {
                      _categoryId = null;
                    }
                  });
                },
              ),
              const SizedBox(height: AppTheme.spacing),
              TextFormField(
                key: const Key('amount-field'),
                controller: _amountController,
                decoration: const InputDecoration(
                  labelText: 'Amount',
                  prefixText: '¥ ',
                  hintText: '0.00',
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Amount is required.';
                  }
                  final int cents;
                  try {
                    cents = MoneyCents.parse(value);
                  } on FormatException {
                    return 'Enter a valid amount.';
                  }
                  if (cents <= 0) {
                    return 'Amount must be greater than 0.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppTheme.spacing),
              DropdownButtonFormField<int>(
                key: const Key('category-dropdown'),
                decoration: const InputDecoration(labelText: 'Category'),
                initialValue: _categoryId,
                items: [
                  for (final c in categories)
                    DropdownMenuItem(value: c.id, child: Text(c.name)),
                ],
                onChanged: (value) => setState(() => _categoryId = value),
                validator: (value) =>
                    value == null ? 'Please choose a category.' : null,
              ),
              const SizedBox(height: AppTheme.spacing),
              OutlinedButton.icon(
                key: const Key('date-picker'),
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today),
                label: Text(
                  'Date: ${MaterialLocalizations.of(context).formatMediumDate(_date)}',
                ),
              ),
              const SizedBox(height: AppTheme.spacing),
              TextFormField(
                key: const Key('note-field'),
                controller: _noteController,
                decoration: const InputDecoration(
                  labelText: 'Note (optional)',
                  hintText: 'e.g. lunch with friends',
                ),
                maxLength: 120,
              ),
              if (_saveError != null) ...[
                const SizedBox(height: AppTheme.spacingSmall),
                Text(
                  _saveError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: AppTheme.spacing),
              FilledButton(
                key: const Key('save-button'),
                onPressed: _saving ? null : _save,
                child: Text(isEdit ? 'Save Changes' : 'Add Transaction'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}