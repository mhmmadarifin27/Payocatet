import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/payment_methods.dart';
import '../core/utils/formatters.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../models/transaction_type.dart';
import '../providers/finance_provider.dart';

Future<void> showTransactionFormSheet(
  BuildContext context, {
  TransactionModel? initialTransaction,
  TransactionType initialType = TransactionType.expense,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => TransactionFormSheet(
      initialTransaction: initialTransaction,
      initialType: initialTransaction?.type ?? initialType,
    ),
  );
}

class TransactionFormSheet extends StatefulWidget {
  const TransactionFormSheet({
    super.key,
    this.initialTransaction,
    this.initialType = TransactionType.expense,
  });

  final TransactionModel? initialTransaction;
  final TransactionType initialType;

  @override
  State<TransactionFormSheet> createState() => _TransactionFormSheetState();
}

class _TransactionFormSheetState extends State<TransactionFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;

  late TransactionType _type;
  late DateTime _selectedDate;
  late String _paymentMethod;
  String? _selectedCategoryId;
  bool _isSaving = false;

  static const List<int> _quickAmounts = [15000, 25000, 50000, 100000];

  bool get _isEditing => widget.initialTransaction != null;

  @override
  void initState() {
    super.initState();
    final tx = widget.initialTransaction;
    _type = tx?.type ?? widget.initialType;
    _selectedDate = Formatters.stripTime(tx?.date ?? DateTime.now());
    _paymentMethod = tx?.paymentMethod ?? PaymentMethods.cash;
    _selectedCategoryId = tx?.categoryId;
    _amountController = TextEditingController(
      text: tx != null ? Formatters.formatNumber(tx.amount) : '',
    );
    _noteController = TextEditingController(text: tx?.note ?? '');
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _ensureValidCategory(List<CategoryModel> available) {
    if (available.isEmpty) return;
    final stillAvailable =
        available.any((cat) => cat.id == _selectedCategoryId);
    if (!stillAvailable) {
      // Saat edit transaksi dengan kategori arsip, pertahankan id kategori lama bila tipenya sama
      final initialTx = widget.initialTransaction;
      if (initialTx != null &&
          initialTx.type == _type &&
          _selectedCategoryId == initialTx.categoryId) {
        return;
      }
      _selectedCategoryId = available.first.id;
    }
  }

  void _addQuickAmount(int delta) {
    final current = Formatters.parseAmount(_amountController.text);
    final updated = current + delta;
    final formatted = Formatters.formatNumber(updated);
    _amountController.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = Formatters.stripTime(picked));
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final amount = Formatters.parseAmount(_amountController.text);
    if (amount <= 0) return;

    final provider = context.read<FinanceProvider>();
    final available = provider.activeCategories(type: _type);
    final categoryId = _selectedCategoryId ??
        (available.isNotEmpty ? available.first.id : null);
    if (categoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Buat minimal 1 kategori aktif terlebih dahulu.'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final existing = widget.initialTransaction;
      final tx = TransactionModel(
        id: existing?.id ?? '',
        categoryId: categoryId,
        recurringId: existing?.recurringId,
        type: _type,
        amount: amount,
        note: _noteController.text.trim(),
        paymentMethod: _paymentMethod,
        date: _selectedDate,
        createdAt: existing?.createdAt,
      );
      await provider.saveTransaction(tx);
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                _isEditing
                    ? 'Transaksi diperbarui'
                    : '${_type.label} ${Formatters.rupiah(amount)} tersimpan',
              ),
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteCurrent() async {
    final tx = widget.initialTransaction;
    if (tx == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Transaksi?'),
        content: Text(
          'Hapus ${tx.type.label.toLowerCase()} ${Formatters.rupiah(tx.amount)} ini?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<FinanceProvider>().deleteTransaction(tx.id);
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final provider = context.read<FinanceProvider>();
    final categories = provider.activeCategories(type: _type);
    _ensureValidCategory(categories);

    // Sertakan kategori lama yang sudah diarsipkan jika sedang mengedit transaksi lama
    final displayCategories = List<CategoryModel>.from(categories);
    if (_selectedCategoryId != null &&
        !displayCategories.any((c) => c.id == _selectedCategoryId)) {
      final archivedCat = provider.categoryById(_selectedCategoryId!);
      if (archivedCat != null && archivedCat.type == _type) {
        displayCategories.insert(0, archivedCat);
      }
    }

    final typeColor =
        _type == TransactionType.expense ? AppColors.expense : AppColors.income;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(
                    _isEditing ? 'Edit Transaksi' : 'Catat Transaksi',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  if (_isEditing)
                    IconButton(
                      tooltip: 'Hapus transaksi',
                      onPressed: _deleteCurrent,
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: colorScheme.error,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              _TypeSegmentToggle(
                selected: _type,
                onChanged: (nextType) {
                  setState(() {
                    _type = nextType;
                    final nextCats = provider.activeCategories(type: nextType);
                    _selectedCategoryId =
                        nextCats.isNotEmpty ? nextCats.first.id : null;
                  });
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                inputFormatters: [ThousandsSeparatorInputFormatter()],
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: typeColor,
                ),
                decoration: InputDecoration(
                  labelText: 'Nominal',
                  prefixText: 'Rp ',
                  prefixStyle: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: typeColor.withValues(alpha: 0.7),
                  ),
                  hintText: '0',
                ),
                validator: (value) {
                  final parsed = Formatters.parseAmount(value ?? '');
                  if (parsed <= 0) {
                    return 'Masukkan nominal lebih dari Rp 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _quickAmounts.map((nominal) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        label: Text('+${nominal ~/ 1000}rb'),
                        onPressed: () => _addQuickAmount(nominal),
                        visualDensity: VisualDensity.compact,
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Kategori ${_type.label}',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (context, constraints) {
                  const spacing = 8.0;
                  final itemWidth = (constraints.maxWidth - (spacing * 3)) / 4;
                  return Wrap(
                    spacing: spacing,
                    runSpacing: 10,
                    children: displayCategories.map((cat) {
                      final isSelected = cat.id == _selectedCategoryId;
                      return SizedBox(
                        width: itemWidth,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () =>
                              setState(() => _selectedCategoryId = cat.id),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? cat.color.withValues(alpha: 0.16)
                                  : colorScheme.surfaceContainerLowest,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isSelected
                                    ? cat.color
                                    : colorScheme.outlineVariant
                                        .withValues(alpha: 0.5),
                                width: isSelected ? 1.8 : 1,
                              ),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: cat.color.withValues(alpha: 0.18),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    cat.icon,
                                    color: cat.color,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  cat.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickDate,
                      icon: const Icon(Icons.calendar_today_rounded, size: 16),
                      label: Text(Formatters.shortDateId(_selectedDate)),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: PaymentMethods.all.map((method) {
                  final selected = method == _paymentMethod;
                  return ChoiceChip(
                    avatar: Icon(
                      PaymentMethods.iconFor(method),
                      size: 16,
                    ),
                    label: Text(method),
                    selected: selected,
                    onSelected: (_) => setState(() => _paymentMethod = method),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _noteController,
                maxLength: 60,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Catatan singkat (opsional)',
                  hintText: 'Mis. Kopi susu, makan siang, gaji...',
                  prefixIcon: Icon(Icons.notes_rounded),
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: _isSaving ? null : _submit,
                icon: const Icon(Icons.check_rounded),
                label: Text(
                  _isEditing ? 'Simpan Perubahan' : 'Simpan ${_type.label}',
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: typeColor,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypeSegmentToggle extends StatelessWidget {
  const _TypeSegmentToggle({
    required this.selected,
    required this.onChanged,
  });

  final TransactionType selected;
  final ValueChanged<TransactionType> onChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentButton(
              label: 'Pengeluaran',
              icon: Icons.arrow_upward_rounded,
              activeColor: AppColors.expense,
              isSelected: selected == TransactionType.expense,
              onTap: () => onChanged(TransactionType.expense),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _SegmentButton(
              label: 'Pemasukan',
              icon: Icons.arrow_downward_rounded,
              activeColor: AppColors.income,
              isSelected: selected == TransactionType.income,
              onTap: () => onChanged(TransactionType.income),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.icon,
    required this.activeColor,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color activeColor;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? Colors.white : colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: isSelected ? Colors.white : colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
