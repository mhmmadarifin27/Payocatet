import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/payment_methods.dart';
import '../core/utils/formatters.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../models/transaction_type.dart';
import '../providers/finance_provider.dart';
import 'category_icon_badge.dart';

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
  final _noteFocusNode = FocusNode();
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;

  late TransactionType _type;
  late DateTime _selectedDate;
  late String _paymentMethod;
  String? _selectedCategoryId;
  bool _isSaving = false;
  bool _keypadExpanded = true;
  bool _isNoteFocused = false;
  String? _amountError;

  // State kalkulator bawaan (mendukung +, -, ×, ÷)
  int? _leftOperand;
  String? _pendingOperator;
  String _currentDigits = '';

  bool get _isEditing => widget.initialTransaction != null;

  bool get _hasPendingExpression =>
      _pendingOperator != null && _currentDigits.isNotEmpty;

  @override
  void initState() {
    super.initState();
    final tx = widget.initialTransaction;
    _type = tx?.type ?? widget.initialType;
    _selectedDate = Formatters.stripTime(tx?.date ?? DateTime.now());
    _paymentMethod = tx?.paymentMethod ?? PaymentMethods.cash;
    _selectedCategoryId = tx?.categoryId ?? widget.initialCategoryId;
    if (tx != null && tx.amount > 0) {
      _currentDigits = tx.amount.toString();
    }
    _amountController = TextEditingController(text: _formatCalculatorDisplay());
    _noteController = TextEditingController(text: tx?.note ?? '');
    _noteFocusNode.addListener(_onNoteFocusChanged);
  }

  void _onNoteFocusChanged() {
    if (!mounted) return;
    setState(() {
      _isNoteFocused = _noteFocusNode.hasFocus;
    });
  }

  @override
  void dispose() {
    _noteFocusNode.removeListener(_onNoteFocusChanged);
    _noteFocusNode.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  String _formatCalculatorDisplay() {
    if (_pendingOperator == null) {
      if (_currentDigits.isEmpty) return '';
      final parsed = int.tryParse(_currentDigits) ?? 0;
      return parsed > 0 ? Formatters.formatNumber(parsed) : '';
    }
    final leftFormatted = Formatters.formatNumber(_leftOperand ?? 0);
    if (_currentDigits.isEmpty) {
      return '$leftFormatted $_pendingOperator';
    }
    final rightFormatted =
        Formatters.formatNumber(int.tryParse(_currentDigits) ?? 0);
    return '$leftFormatted $_pendingOperator $rightFormatted';
  }

  int _evaluateCalculator() {
    final right = int.tryParse(_currentDigits) ?? 0;
    if (_pendingOperator == null) {
      return right;
    }
    final left = _leftOperand ?? 0;
    if (_currentDigits.isEmpty) {
      return left;
    }
    final raw = switch (_pendingOperator) {
      '+' => left + right,
      '-' => left - right,
      '×' => left * right,
      '÷' => right == 0 ? left : (left / right).round(),
      _ => right,
    };
    return raw.clamp(0, 999999999999);
  }

  void _syncAmountController() {
    final text = _formatCalculatorDisplay();
    _amountController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  void _onAmountManualChanged(String raw) {
    // Mendukung input langsung (mis. keyboard fisik / pengujian widget)
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    final trimmed = digits.length > 12 ? digits.substring(0, 12) : digits;
    setState(() {
      _leftOperand = null;
      _pendingOperator = null;
      _currentDigits = trimmed.replaceFirst(RegExp(r'^0+'), '');
      _amountError = null;
      _syncAmountController();
    });
  }

  void _onDigitTap(String digit) {
    _noteFocusNode.unfocus();
    setState(() {
      _amountError = null;
      if (digit == '000') {
        if (_currentDigits.isEmpty) return;
        final next = '${_currentDigits}000';
        _currentDigits = next.length > 12 ? next.substring(0, 12) : next;
      } else if (digit == '0') {
        if (_currentDigits.isEmpty) return;
        if (_currentDigits.length < 12) {
          _currentDigits = '${_currentDigits}0';
        }
      } else {
        if (_currentDigits.length < 12) {
          _currentDigits = '$_currentDigits$digit';
        }
      }
      _syncAmountController();
    });
  }

  void _onOperatorTap(String op) {
    _noteFocusNode.unfocus();
    setState(() {
      _amountError = null;
      if (_pendingOperator != null && _currentDigits.isNotEmpty) {
        final result = _evaluateCalculator();
        _leftOperand = result;
        _pendingOperator = op;
        _currentDigits = '';
      } else if (_pendingOperator != null) {
        _pendingOperator = op;
      } else {
        final current = int.tryParse(_currentDigits) ?? 0;
        if (current <= 0) return;
        _leftOperand = current;
        _pendingOperator = op;
        _currentDigits = '';
      }
      _syncAmountController();
    });
  }

  void _onBackspaceTap() {
    _noteFocusNode.unfocus();
    setState(() {
      _amountError = null;
      if (_currentDigits.isNotEmpty) {
        _currentDigits =
            _currentDigits.substring(0, _currentDigits.length - 1);
      } else if (_pendingOperator != null) {
        _pendingOperator = null;
        final prev = _leftOperand ?? 0;
        _currentDigits = prev > 0 ? prev.toString() : '';
        _leftOperand = null;
      }
      _syncAmountController();
    });
  }

  void _onClearTap() {
    _noteFocusNode.unfocus();
    setState(() {
      _leftOperand = null;
      _pendingOperator = null;
      _currentDigits = '';
      _amountError = null;
      _syncAmountController();
    });
  }

  void _commitExpressionOnly() {
    final result = _evaluateCalculator();
    setState(() {
      _leftOperand = null;
      _pendingOperator = null;
      _currentDigits = result > 0 ? result.toString() : '';
      _amountError = null;
      _syncAmountController();
    });
  }

  void _cyclePaymentMethod() {
    _noteFocusNode.unfocus();
    final idx = PaymentMethods.all.indexOf(_paymentMethod);
    final nextIdx = (idx + 1) % PaymentMethods.all.length;
    setState(() => _paymentMethod = PaymentMethods.all[nextIdx]);
  }

  IconData _paymentIcon(String method) {
    if (method == PaymentMethods.qris) return Icons.qr_code_2_rounded;
    if (method == PaymentMethods.transfer) return Icons.account_balance_outlined;
    return Icons.payments_outlined;
  }

  String _paymentShortLabel(String method) {
    if (method == PaymentMethods.qris) return 'QRIS';
    return method;
  }

  String _datePillLabel() {
    final today = Formatters.stripTime(DateTime.now());
    if (_selectedDate == today) return 'HARI INI';
    final yesterday = today.subtract(const Duration(days: 1));
    if (_selectedDate == yesterday) return 'KEMARIN';
    final parts = Formatters.shortDateId(_selectedDate).split(' ');
    return '${parts[0]} ${parts[1]}'.toUpperCase();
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

  Future<void> _pickDate() async {
    _noteFocusNode.unfocus();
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

  Future<void> _handleConfirmKey() async {
    if (_hasPendingExpression) {
      _commitExpressionOnly();
      return;
    }
    await _submit();
  }

  Future<void> _submit() async {
    _noteFocusNode.unfocus();
    if (_pendingOperator != null) {
      _commitExpressionOnly();
    }

    final amount = _evaluateCalculator();
    if (amount <= 0) {
      setState(() => _amountError = 'Masukkan nominal lebih dari Rp 0');
      return;
    }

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

    setState(() {
      _isSaving = true;
      _amountError = null;
    });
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

    final selectedCategory = displayCategories.cast<CategoryModel?>().firstWhere(
          (c) => c?.id == _selectedCategoryId,
          orElse: () =>
              displayCategories.isNotEmpty ? displayCategories.first : null,
        );

    final showKeypadGrid = _keypadExpanded && !_isNoteFocused;
    final panelBg =
        isDark ? AppColors.charcoalCard : AppColors.goldenYellow;
    final softKeyBg = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : const Color(0xFFFFF4CC);
    final digitKeyBg = isDark ? AppColors.darkSurface : Colors.white;
    final keyTextColor = isDark ? Colors.white : AppColors.charcoalDark;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.90,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Bagian Atas: Header + Toggle Pengeluaran/Pemasukan + Grid Kategori
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                  child: Column(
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
                      const SizedBox(height: 6),
                      _TypeSegmentToggle(
                        selected: _type,
                        onChanged: (nextType) {
                          setState(() {
                            _type = nextType;
                            final nextCats =
                                provider.activeCategories(type: nextType);
                            _selectedCategoryId =
                                nextCats.isNotEmpty ? nextCats.first.id : null;
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          const spacing = 8.0;
                          final itemWidth =
                              (constraints.maxWidth - (spacing * 3)) / 4;
                          return Wrap(
                            spacing: spacing,
                            runSpacing: 8,
                            children: displayCategories.map((cat) {
                              final isSelected = cat.id == _selectedCategoryId;
                              final shortLabel = cat.name.split(' ').first;
                              return SizedBox(
                                width: itemWidth,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: () {
                                    _noteFocusNode.unfocus();
                                    setState(
                                      () => _selectedCategoryId = cat.id,
                                    );
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 8,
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
                                        CategoryIconBadge(
                                          iconKey: cat.iconKey,
                                          color: cat.color,
                                          size: 36,
                                          showShadow: false,
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          shortLabel,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.center,
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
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
                    ],
                  ),
                ),
              ),

              // Panel Keypad Kalkulator Bawaan bergaya Gambar 1 (tema Kuning Emas PayoCatet)
              Container(
                decoration: BoxDecoration(
                  color: panelBg,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 14,
                      offset: const Offset(0, -3),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Handle kecil ^ / v untuk buka-tutup keypad
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            _noteFocusNode.unfocus();
                            setState(() => _keypadExpanded = !_keypadExpanded);
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Icon(
                              showKeypadGrid
                                  ? Icons.keyboard_arrow_down_rounded
                                  : Icons.keyboard_arrow_up_rounded,
                              size: 20,
                              color: isDark
                                  ? AppColors.goldenYellow
                                  : AppColors.charcoalDark
                                      .withValues(alpha: 0.72),
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),

                        // Baris 0: Tombol Metode Bayar (kiri) + Bar Catatan & Nominal (kanan)
                        Row(
                          children: [
                            // Pil Metode Bayar (ketuk untuk ganti Tunai / QRIS / Transfer)
                            _CalcPillKey(
                              height: 46,
                              width: 82,
                              backgroundColor: softKeyBg,
                              onTap: _cyclePaymentMethod,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    _paymentIcon(_paymentMethod),
                                    size: 16,
                                    color: keyTextColor,
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    _paymentShortLabel(_paymentMethod),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: keyTextColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            // Kotak Putih Gabungan: Catatan (kiri) + Nominal Rp (kanan)
                            Expanded(
                              child: Container(
                                height: 46,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10),
                                decoration: BoxDecoration(
                                  color: digitKeyBg,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: _amountError != null
                                        ? colorScheme.error
                                        : AppColors.charcoalDark
                                            .withValues(alpha: 0.12),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      flex: 5,
                                      child: TextFormField(
                                        controller: _noteController,
                                        focusNode: _noteFocusNode,
                                        maxLength: 60,
                                        textInputAction: TextInputAction.done,
                                        onFieldSubmitted: (_) =>
                                            _noteFocusNode.unfocus(),
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: keyTextColor,
                                        ),
                                        decoration: InputDecoration(
                                          hintText: 'Catatan singkat (opsional)',
                                          counterText: '',
                                          isDense: true,
                                          filled: false,
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                            vertical: 10,
                                          ),
                                          border: InputBorder.none,
                                          enabledBorder: InputBorder.none,
                                          focusedBorder: InputBorder.none,
                                          hintStyle: TextStyle(
                                            fontSize: 12.5,
                                            color: colorScheme.onSurfaceVariant
                                                .withValues(alpha: 0.72),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Rp',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(width: 3),
                                    Expanded(
                                      flex: 5,
                                      child: TextFormField(
                                        controller: _amountController,
                                        keyboardType: TextInputType.none,
                                        textAlign: TextAlign.right,
                                        onTap: () {
                                          _noteFocusNode.unfocus();
                                          if (!_keypadExpanded) {
                                            setState(
                                              () => _keypadExpanded = true,
                                            );
                                          }
                                        },
                                        onChanged: _onAmountManualChanged,
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w900,
                                          color: keyTextColor,
                                          letterSpacing: -0.3,
                                        ),
                                        decoration: InputDecoration(
                                          labelText: 'Nominal',
                                          floatingLabelBehavior:
                                              FloatingLabelBehavior.never,
                                          hintText: '0',
                                          isDense: true,
                                          filled: false,
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                            vertical: 10,
                                          ),
                                          border: InputBorder.none,
                                          enabledBorder: InputBorder.none,
                                          focusedBorder: InputBorder.none,
                                          hintStyle: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w900,
                                            color: keyTextColor
                                                .withValues(alpha: 0.35),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),

                        if (_amountError != null) ...[
                          const SizedBox(height: 5),
                          Text(
                            _amountError!,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? const Color(0xFFFCA5A5)
                                  : const Color(0xFF991B1B),
                            ),
                          ),
                        ],

                        if (_isNoteFocused) ...[
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            height: 44,
                            child: FilledButton.icon(
                              onPressed: _isSaving ? null : _submit,
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.charcoalDark,
                                foregroundColor: AppColors.goldenYellow,
                              ),
                              icon: const Icon(Icons.check_rounded, size: 18),
                              label: Text(
                                _isEditing
                                    ? 'Simpan Perubahan'
                                    : 'Simpan ${_type.label}',
                              ),
                            ),
                          ),
                        ] else if (showKeypadGrid) ...[
                          const SizedBox(height: 8),
                          // Baris 1: Ikon Kategori | HARI INI | C (Clear) | ✓ / = (Simpan)
                          Row(
                            children: [
                              Expanded(
                                child: _CalcPillKey(
                                  backgroundColor: softKeyBg,
                                  onTap: () => setState(
                                    () => _keypadExpanded = !_keypadExpanded,
                                  ),
                                  child: selectedCategory != null
                                      ? CategoryIconBadge(
                                          iconKey: selectedCategory.iconKey,
                                          color: selectedCategory.color,
                                          size: 28,
                                          showShadow: false,
                                        )
                                      : Icon(
                                          Icons.category_rounded,
                                          size: 20,
                                          color: keyTextColor,
                                        ),
                                ),
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: _CalcPillKey(
                                  backgroundColor: softKeyBg,
                                  onTap: _pickDate,
                                  child: Text(
                                    _datePillLabel(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w900,
                                      color: keyTextColor,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: _CalcPillKey(
                                  backgroundColor: softKeyBg,
                                  onTap: _onClearTap,
                                  child: Text(
                                    'C',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w900,
                                      color: keyTextColor,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: _CalcPillKey(
                                  key: const ValueKey('calc_confirm_key'),
                                  backgroundColor: AppColors.charcoalDark,
                                  onTap: _isSaving ? null : _handleConfirmKey,
                                  child: _isSaving
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.2,
                                            color: AppColors.goldenYellow,
                                          ),
                                        )
                                      : _hasPendingExpression
                                          ? const Text(
                                              '=',
                                              style: TextStyle(
                                                fontSize: 22,
                                                fontWeight: FontWeight.w900,
                                                color: AppColors.goldenYellow,
                                              ),
                                            )
                                          : const Icon(
                                              Icons.check_rounded,
                                              size: 24,
                                              color: AppColors.goldenYellow,
                                            ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 7),

                          // Baris 2: × | 7 | 8 | 9
                          Row(
                            children: [
                              Expanded(
                                child: _CalcPillKey(
                                  backgroundColor: softKeyBg,
                                  onTap: () => _onOperatorTap('×'),
                                  child: _calcLabel('×', keyTextColor, 20),
                                ),
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: _CalcPillKey(
                                  backgroundColor: digitKeyBg,
                                  onTap: () => _onDigitTap('7'),
                                  child: _calcLabel('7', keyTextColor, 20),
                                ),
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: _CalcPillKey(
                                  backgroundColor: digitKeyBg,
                                  onTap: () => _onDigitTap('8'),
                                  child: _calcLabel('8', keyTextColor, 20),
                                ),
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: _CalcPillKey(
                                  backgroundColor: digitKeyBg,
                                  onTap: () => _onDigitTap('9'),
                                  child: _calcLabel('9', keyTextColor, 20),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 7),

                          // Baris 3: ÷ | 4 | 5 | 6
                          Row(
                            children: [
                              Expanded(
                                child: _CalcPillKey(
                                  backgroundColor: softKeyBg,
                                  onTap: () => _onOperatorTap('÷'),
                                  child: _calcLabel('÷', keyTextColor, 20),
                                ),
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: _CalcPillKey(
                                  backgroundColor: digitKeyBg,
                                  onTap: () => _onDigitTap('4'),
                                  child: _calcLabel('4', keyTextColor, 20),
                                ),
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: _CalcPillKey(
                                  backgroundColor: digitKeyBg,
                                  onTap: () => _onDigitTap('5'),
                                  child: _calcLabel('5', keyTextColor, 20),
                                ),
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: _CalcPillKey(
                                  backgroundColor: digitKeyBg,
                                  onTap: () => _onDigitTap('6'),
                                  child: _calcLabel('6', keyTextColor, 20),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 7),

                          // Baris 4: - | 1 | 2 | 3
                          Row(
                            children: [
                              Expanded(
                                child: _CalcPillKey(
                                  backgroundColor: softKeyBg,
                                  onTap: () => _onOperatorTap('-'),
                                  child: _calcLabel('-', keyTextColor, 22),
                                ),
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: _CalcPillKey(
                                  backgroundColor: digitKeyBg,
                                  onTap: () => _onDigitTap('1'),
                                  child: _calcLabel('1', keyTextColor, 20),
                                ),
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: _CalcPillKey(
                                  backgroundColor: digitKeyBg,
                                  onTap: () => _onDigitTap('2'),
                                  child: _calcLabel('2', keyTextColor, 20),
                                ),
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: _CalcPillKey(
                                  backgroundColor: digitKeyBg,
                                  onTap: () => _onDigitTap('3'),
                                  child: _calcLabel('3', keyTextColor, 20),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 7),

                          // Baris 5: + | 000 | 0 | ⌫
                          Row(
                            children: [
                              Expanded(
                                child: _CalcPillKey(
                                  backgroundColor: softKeyBg,
                                  onTap: () => _onOperatorTap('+'),
                                  child: _calcLabel('+', keyTextColor, 21),
                                ),
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: _CalcPillKey(
                                  backgroundColor: digitKeyBg,
                                  onTap: () => _onDigitTap('000'),
                                  child: _calcLabel('000', keyTextColor, 16),
                                ),
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: _CalcPillKey(
                                  backgroundColor: digitKeyBg,
                                  onTap: () => _onDigitTap('0'),
                                  child: _calcLabel('0', keyTextColor, 20),
                                ),
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: _CalcPillKey(
                                  key: const ValueKey('calc_backspace_key'),
                                  backgroundColor: softKeyBg,
                                  onTap: _onBackspaceTap,
                                  onLongPress: _onClearTap,
                                  child: Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color: AppColors.expense
                                          .withValues(alpha: 0.18),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.backspace_outlined,
                                      size: 16,
                                      color: isDark
                                          ? const Color(0xFFFCA5A5)
                                          : AppColors.expense,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ] else ...[
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            height: 44,
                            child: FilledButton.icon(
                              onPressed: _isSaving ? null : _submit,
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.charcoalDark,
                                foregroundColor: AppColors.goldenYellow,
                              ),
                              icon: const Icon(Icons.check_rounded, size: 18),
                              label: Text(
                                _isEditing
                                    ? 'Simpan Perubahan'
                                    : 'Simpan ${_type.label}',
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _calcLabel(String text, Color color, double size) {
    return Text(
      text,
      style: TextStyle(
        fontSize: size,
        fontWeight: FontWeight.w800,
        color: color,
      ),
    );
  }
}

class _CalcPillKey extends StatelessWidget {
  const _CalcPillKey({
    super.key,
    required this.backgroundColor,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.height = 42,
    this.width,
  });

  final Color backgroundColor;
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double height;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(999),
      elevation: 1,
      shadowColor: Colors.black.withValues(alpha: 0.14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: SizedBox(
          width: width,
          height: height,
          child: Center(child: child),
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
        padding: const EdgeInsets.symmetric(vertical: 8),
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
