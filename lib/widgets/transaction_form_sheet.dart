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
  String? initialCategoryId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (_) => TransactionFormSheet(
      initialTransaction: initialTransaction,
      initialType: initialTransaction?.type ?? initialType,
      initialCategoryId: initialTransaction?.categoryId ?? initialCategoryId,
    ),
  );
}

class TransactionFormSheet extends StatefulWidget {
  const TransactionFormSheet({
    super.key,
    this.initialTransaction,
    this.initialType = TransactionType.expense,
    this.initialCategoryId,
  });

  final TransactionModel? initialTransaction;
  final TransactionType initialType;
  final String? initialCategoryId;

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
    _selectedCategoryId = tx?.categoryId ?? widget.initialCategoryId;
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
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;
    final provider = context.read<FinanceProvider>();
    final categories = provider.activeCategories(type: _type);
    _ensureValidCategory(categories);

    final displayCategories = List<CategoryModel>.from(categories);
    if (_selectedCategoryId != null &&
        !displayCategories.any((c) => c.id == _selectedCategoryId)) {
      final archivedCat = provider.categoryById(_selectedCategoryId!);
      if (archivedCat != null && archivedCat.type == _type) {
        displayCategories.insert(0, archivedCat);
      }
    }

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(
                    _isEditing
                        ? 'Edit Transaksi'
                        : 'Catat ${_type.label}',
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
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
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
              const SizedBox(height: 14),
              // Kotak input nominal besar berlatar Soft Cream (#FEF3C7) sesuai Layar 3 PDF
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.goldenYellow.withValues(alpha: 0.14)
                      : AppColors.softCream,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppColors.goldenYellow,
                    width: 1.6,
                  ),
                ),
                child: TextFormField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  inputFormatters: [ThousandsSeparatorInputFormatter()],
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: isDark ? Colors.white : AppColors.charcoalDark,
                    letterSpacing: -0.5,
                  ),
                  decoration: InputDecoration(
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                    labelText: 'Nominal',
                    floatingLabelBehavior: FloatingLabelBehavior.never,
                    prefixText: 'Rp ',
                    prefixStyle: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: isDark
                          ? AppColors.goldenYellow
                          : AppColors.charcoalDark,
                    ),
                    hintText: '0',
                    hintStyle: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: (isDark ? Colors.white : AppColors.charcoalDark)
                          .withValues(alpha: 0.3),
                    ),
                  ),
                  validator: (value) {
                    if (Formatters.parseAmount(value ?? '') <= 0) {
                      return 'Masukkan nominal lebih dari Rp 0';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _quickAmounts.map((nominal) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        label: Text(
                          '+${nominal ~/ 1000}rb',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        onPressed: () => _addQuickAmount(nominal),
                        visualDensity: VisualDensity.compact,
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Pilih Kategori',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w800,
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
                      final shortLabel = cat.name.split(' ').first;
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
                                  ? AppColors.goldenYellow
                                  : colorScheme.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.charcoalDark
                                    : colorScheme.outlineVariant
                                        .withValues(alpha: 0.55),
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
                                    color: isSelected
                                        ? AppColors.charcoalDark
                                            .withValues(alpha: 0.12)
                                        : cat.color.withValues(alpha: 0.16),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    cat.icon,
                                    color: isSelected
                                        ? AppColors.charcoalDark
                                        : cat.color,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  shortLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: isSelected
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: isSelected
                                        ? AppColors.charcoalDark
                                        : null,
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
              Text(
                'Metode Bayar',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: PaymentMethods.all.map((method) {
                  final selected = method == _paymentMethod;
                  final shortName =
                      method == PaymentMethods.qris ? 'QRIS' : method;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: method == PaymentMethods.all.last ? 0 : 8,
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () => setState(() => _paymentMethod = method),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.charcoalDark
                                : colorScheme.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: selected
                                  ? AppColors.charcoalDark
                                  : colorScheme.outlineVariant,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            shortName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? Colors.white
                                  : colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: _pickDate,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 13,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: colorScheme.outlineVariant),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.calendar_today_rounded,
                        size: 18,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        Formatters.shortDateId(_selectedDate),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _noteController,
                maxLength: 60,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Catatan singkat (opsional)',
                  hintText: 'Mis. Pempek & es kacang merah',
                  prefixIcon: Icon(Icons.notes_rounded),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  onPressed: _isSaving ? null : _submit,
                  icon: const Icon(Icons.check_rounded),
                  label: Text(
                    _isEditing ? 'Simpan Perubahan' : 'Simpan ${_type.label}',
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
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentButton(
              label: 'Pengeluaran',
              isSelected: selected == TransactionType.expense,
              onTap: () => onChanged(TransactionType.expense),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _SegmentButton(
              label: 'Pemasukan',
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
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.charcoalDark : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: isSelected ? Colors.white : colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
