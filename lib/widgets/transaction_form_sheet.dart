import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_theme_palette.dart';
import '../core/constants/payment_methods.dart';
import '../core/utils/formatters.dart';
import '../core/utils/receipt_parser.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../models/transaction_type.dart';
import '../providers/finance_provider.dart';
import '../services/receipt_scanner_service.dart';
import 'category_icon_badge.dart';
import 'keyboard_inset_padding.dart';
import 'receipt_scan_review_sheet.dart';

enum _KeypadMode { amount, note }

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
    builder: (_) => KeyboardInsetPadding(
      child: TransactionFormSheet(
        initialTransaction: initialTransaction,
        initialType: initialTransaction?.type ?? initialType,
        initialCategoryId: initialTransaction?.categoryId ?? initialCategoryId,
      ),
    ),
  );
}

class TransactionFormSheet extends StatefulWidget {
  const TransactionFormSheet({
    super.key,
    this.initialTransaction,
    this.initialType = TransactionType.expense,
    this.initialCategoryId,
    this.scannerService,
  });

  final TransactionModel? initialTransaction;
  final TransactionType initialType;
  final String? initialCategoryId;
  final ReceiptScannerService? scannerService;

  @override
  State<TransactionFormSheet> createState() => _TransactionFormSheetState();
}

class _TransactionFormSheetState extends State<TransactionFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _noteFocusNode = FocusNode();
  final _amountFocusNode = FocusNode();
  late final PageController _categoryPageController;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;

  late TransactionType _type;
  late DateTime _selectedDate;
  late String _paymentMethod;
  String? _selectedCategoryId;
  int _categoryPage = 0;
  bool _isSaving = false;
  bool _isScanningReceipt = false;
  String? _scanBannerMessage;
  late final ReceiptScannerService _scannerService;
  bool _keypadExpanded = true;
  _KeypadMode _keypadMode = _KeypadMode.amount;
  bool _isShiftOn = true;
  bool _isSymbolLayer = false;
  String? _amountError;

  static const int _categoriesPerPage = 8;

  // State kalkulator bawaan (mendukung +, -, ×, ÷)
  int? _leftOperand;
  String? _pendingOperator;
  String _currentDigits = '';

  static const int _maxNoteLength = 60;

  static const List<String> _qwertyRow1 = [
    'q', 'w', 'e', 'r', 't', 'y', 'u', 'i', 'o', 'p',
  ];
  static const List<String> _qwertyRow2 = [
    'a', 's', 'd', 'f', 'g', 'h', 'j', 'k', 'l',
  ];
  static const List<String> _qwertyRow3 = [
    'z', 'x', 'c', 'v', 'b', 'n', 'm',
  ];

  static const List<String> _symbolRow1 = [
    '1', '2', '3', '4', '5', '6', '7', '8', '9', '0',
  ];
  static const List<String> _symbolRow2 = [
    '-', '/', ':', ';', '(', ')', '&', '@', '+',
  ];
  static const List<String> _symbolRow3 = [
    '.', ',', '?', '!', "'", '#', '%',
  ];

  bool get _isEditing => widget.initialTransaction != null;

  bool get _hasPendingExpression =>
      _pendingOperator != null && _currentDigits.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _scannerService = widget.scannerService ?? ReceiptScannerService();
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
    _isShiftOn = _noteController.text.isEmpty;

    final initialCats =
        context.read<FinanceProvider>().activeCategories(type: _type);
    final selectedIdx = _selectedCategoryId != null
        ? initialCats.indexWhere((c) => c.id == _selectedCategoryId)
        : -1;
    _categoryPage = selectedIdx >= 0 ? selectedIdx ~/ _categoriesPerPage : 0;
    _categoryPageController = PageController(initialPage: _categoryPage);

    _noteFocusNode.addListener(() {
      if (_noteFocusNode.hasFocus && mounted) {
        setState(() {
          _keypadMode = _KeypadMode.note;
          _keypadExpanded = true;
          _isShiftOn = _noteController.text.isEmpty;
        });
      }
    });
    _amountFocusNode.addListener(() {
      if (_amountFocusNode.hasFocus && mounted) {
        setState(() {
          _keypadMode = _KeypadMode.amount;
          _keypadExpanded = true;
        });
      }
    });
  }

  @override
  void dispose() {
    _categoryPageController.dispose();
    _noteFocusNode.dispose();
    _amountFocusNode.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  String _shortCategoryLabel(CategoryModel cat) {
    final lower = cat.name.trim().toLowerCase();
    if (lower == 'pemasukan lainnya') return 'Lainnya';
    if (lower == 'uang harian') return 'Uang Harian';
    return cat.name.split(' ').first;
  }

  // --- Logika Kalkulator ---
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

  void _onCalcBackspaceTap() {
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

  void _onCalcClearTap() {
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

  // --- Logika Keyboard Catatan QWERTY Bawaan ---
  void _onNoteCharTap(String char) {
    final current = _noteController.text;
    if (current.length >= _maxNoteLength) return;
    final nextText = '$current$char';
    _noteController.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: nextText.length),
    );
    setState(() {
      if (!_isSymbolLayer && _isShiftOn && char.trim().isNotEmpty) {
        _isShiftOn = false;
      }
    });
  }

  void _onNoteBackspaceTap() {
    final current = _noteController.text;
    if (current.isEmpty) return;
    final nextText = current.substring(0, current.length - 1);
    _noteController.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: nextText.length),
    );
    setState(() {
      if (nextText.isEmpty) {
        _isShiftOn = true;
      }
    });
  }

  void _onNoteClearTap() {
    _noteController.clear();
    setState(() => _isShiftOn = true);
  }

  void _switchToAmountMode() {
    _noteFocusNode.unfocus();
    setState(() {
      _keypadMode = _KeypadMode.amount;
      _keypadExpanded = true;
    });
  }

  void _switchToNoteMode() {
    _amountFocusNode.unfocus();
    setState(() {
      _keypadMode = _KeypadMode.note;
      _keypadExpanded = true;
      _isShiftOn = _noteController.text.isEmpty;
    });
  }

  void _cyclePaymentMethod() {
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
    if (_keypadMode == _KeypadMode.amount && _hasPendingExpression) {
      _commitExpressionOnly();
      return;
    }
    await _submit();
  }

  Future<void> _submit() async {
    if (_pendingOperator != null) {
      _commitExpressionOnly();
    }

    final amount = _evaluateCalculator();
    if (amount <= 0) {
      setState(() {
        _amountError = 'Masukkan nominal lebih dari Rp 0';
        _keypadMode = _KeypadMode.amount;
        _keypadExpanded = true;
      });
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
        createdAt: existing?.createdAt ?? DateTime.now(),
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

  Future<void> _openScanReceiptSourceSheet() async {
    if (_isScanningReceipt) return;
    final accent = context.accent;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final chosen = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      backgroundColor: theme.colorScheme.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: isDark
                            ? accent.primary.withValues(alpha: 0.2)
                            : accent.soft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.document_scanner_rounded,
                        size: 20,
                        color: accent.adaptiveLabel(isDark),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Scan Nota / Struk',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Nominal, nama toko & tanggal terisi otomatis secara offline.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _ScanSourceOptionCard(
                        key: const ValueKey('scan_source_camera'),
                        icon: Icons.photo_camera_rounded,
                        title: 'Kamera',
                        subtitle: 'Foto struk langsung',
                        accentColor: accent.adaptiveLabel(isDark),
                        tintColor: isDark
                            ? accent.primary.withValues(alpha: 0.16)
                            : accent.soft,
                        onTap: () =>
                            Navigator.of(sheetCtx).pop(ImageSource.camera),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ScanSourceOptionCard(
                        key: const ValueKey('scan_source_gallery'),
                        icon: Icons.photo_library_rounded,
                        title: 'Galeri',
                        subtitle: 'Pilih foto struk',
                        accentColor: accent.adaptiveLabel(isDark),
                        tintColor: isDark
                            ? accent.primary.withValues(alpha: 0.16)
                            : accent.soft,
                        onTap: () =>
                            Navigator.of(sheetCtx).pop(ImageSource.gallery),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    if (chosen == null || !mounted) return;
    await _scanReceipt(chosen);
  }

  Future<void> _scanReceipt(ImageSource source) async {
    final provider = context.read<FinanceProvider>();
    final expenseCategories =
        provider.activeCategories(type: TransactionType.expense);

    setState(() {
      _isScanningReceipt = true;
      _amountError = null;
    });

    try {
      final result = await _scannerService.scanFromSource(
        source: source,
        activeExpenseCategories: expenseCategories,
      );
      if (!mounted) return;
      if (result == null) return;

      if (!result.hasUsefulData) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                _scannerService.isSupported
                    ? 'Teks nota kurang terbaca. Coba foto lebih dekat dan terang.'
                    : 'Scan nota otomatis tersedia di HP Android & iOS.',
              ),
              behavior: SnackBarBehavior.floating,
            ),
          );
        return;
      }

      setState(() => _isScanningReceipt = false);

      final decision = await showReceiptScanReviewSheet(
        context,
        result: result,
        activeExpenseCategories: expenseCategories,
      );
      if (!mounted || decision == null) return;

      if (decision.retakeRequested) {
        await _openScanReceiptSourceSheet();
        return;
      }

      if (decision.acceptedResult != null) {
        _applyScanResult(decision.acceptedResult!, expenseCategories);
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Gagal membaca nota. Pastikan izin kamera atau galeri sudah aktif.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _isScanningReceipt = false);
      }
    }
  }

  void _applyScanResult(
    ReceiptScanResult result,
    List<CategoryModel> expenseCategories,
  ) {
    final filledParts = <String>[];

    setState(() {
      _type = TransactionType.expense;
      _amountError = null;

      if (result.totalAmount != null && result.totalAmount! > 0) {
        _leftOperand = null;
        _pendingOperator = null;
        _currentDigits = result.totalAmount!.toString();
        _syncAmountController();
        filledParts.add('nominal');
      }

      if (result.merchantName != null &&
          result.merchantName!.trim().isNotEmpty) {
        final rawMerchant = result.merchantName!.trim();
        final trimmed = rawMerchant.length > _maxNoteLength
            ? rawMerchant.substring(0, _maxNoteLength).trim()
            : rawMerchant;
        _noteController.value = TextEditingValue(
          text: trimmed,
          selection: TextSelection.collapsed(offset: trimmed.length),
        );
        _isShiftOn = false;
        filledParts.add('toko');
      }

      if (result.date != null) {
        _selectedDate = Formatters.stripTime(result.date!);
        filledParts.add('tanggal');
      }

      if (result.suggestedPaymentMethod != null) {
        _paymentMethod = result.suggestedPaymentMethod!;
      }

      if (result.suggestedCategoryId != null &&
          expenseCategories.any((c) => c.id == result.suggestedCategoryId)) {
        _selectedCategoryId = result.suggestedCategoryId;
      } else if (_selectedCategoryId == null ||
          !expenseCategories.any((c) => c.id == _selectedCategoryId)) {
        _selectedCategoryId =
            expenseCategories.isNotEmpty ? expenseCategories.first.id : null;
      }

      final targetIdx = _selectedCategoryId != null
          ? expenseCategories.indexWhere((c) => c.id == _selectedCategoryId)
          : -1;
      _categoryPage = targetIdx >= 0 ? targetIdx ~/ _categoriesPerPage : 0;

      if (result.totalAmount != null && result.totalAmount! > 0) {
        _scanBannerMessage =
            'Hasil scan terisi (${filledParts.join(', ')}) — cek dulu sebelum simpan.';
      } else {
        _scanBannerMessage =
            'Info nota terdeteksi — lengkapi nominal total sebelum simpan.';
      }
    });

    if (_categoryPageController.hasClients) {
      _categoryPageController.jumpToPage(_categoryPage);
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

    final accent = context.accent;
    final panelBg = isDark ? AppColors.charcoalCard : accent.primary;
    final softKeyBg = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : accent.soft;
    final digitKeyBg = isDark ? AppColors.darkSurface : Colors.white;
    final keyTextColor = isDark ? Colors.white : AppColors.charcoalDark;
    final isAmountMode = _keypadMode == _KeypadMode.amount;
    final isNoteMode = _keypadMode == _KeypadMode.note;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.92,
      ),
      child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Bagian Atas: Header + Toggle Pengeluaran/Pemasukan + Grid Kategori
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _isEditing
                                  ? 'Edit Transaksi'
                                  : 'Catat ${_type.label}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (!_isEditing) ...[
                            const SizedBox(width: 8),
                            Material(
                              color: isDark
                                  ? accent.primary.withValues(alpha: 0.18)
                                  : accent.soft,
                              borderRadius: BorderRadius.circular(12),
                              child: InkWell(
                                key: const ValueKey('scan_receipt_button'),
                                borderRadius: BorderRadius.circular(12),
                                onTap: _isScanningReceipt
                                    ? null
                                    : _openScanReceiptSourceSheet,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: accent.primary
                                          .withValues(alpha: 0.35),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (_isScanningReceipt)
                                        SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: accent.adaptiveLabel(isDark),
                                          ),
                                        )
                                      else
                                        Icon(
                                          Icons.document_scanner_rounded,
                                          size: 16,
                                          color: accent.adaptiveLabel(isDark),
                                        ),
                                      const SizedBox(width: 5),
                                      Text(
                                        _isScanningReceipt
                                            ? 'Memindai...'
                                            : 'Scan Nota',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: accent.adaptiveLabel(isDark),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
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
                            _categoryPage = 0;
                          });
                          if (_categoryPageController.hasClients) {
                            _categoryPageController.jumpToPage(0);
                          }
                        },
                      ),
                      if (_scanBannerMessage != null) ...[
                        const SizedBox(height: 8),
                        Container(
                          key: const ValueKey('scan_result_banner'),
                          padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
                          decoration: BoxDecoration(
                            color: isDark
                                ? accent.primary.withValues(alpha: 0.16)
                                : accent.soft,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: accent.primary.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.auto_awesome_rounded,
                                size: 16,
                                color: accent.adaptiveLabel(isDark),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _scanBannerMessage!,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                              ),
                              InkWell(
                                borderRadius: BorderRadius.circular(999),
                                onTap: () =>
                                    setState(() => _scanBannerMessage = null),
                                child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 16,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      // Grid Kategori 8 item per halaman (4x2) yang bisa digeser ke samping
                      Builder(
                        builder: (context) {
                          final pageCount = displayCategories.isEmpty
                              ? 1
                              : ((displayCategories.length - 1) ~/
                                      _categoriesPerPage) +
                                  1;
                          return Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                height: 158,
                                child: PageView.builder(
                                  controller: _categoryPageController,
                                  itemCount: pageCount,
                                  onPageChanged: (page) =>
                                      setState(() => _categoryPage = page),
                                  itemBuilder: (context, pageIndex) {
                                    final start =
                                        pageIndex * _categoriesPerPage;
                                    final end = (start + _categoriesPerPage)
                                        .clamp(0, displayCategories.length);
                                    final pageItems =
                                        displayCategories.sublist(start, end);

                                    return LayoutBuilder(
                                      builder: (context, constraints) {
                                        const spacing = 8.0;
                                        final itemWidth =
                                            (constraints.maxWidth -
                                                    (spacing * 3)) /
                                                4;
                                        return Wrap(
                                          spacing: spacing,
                                          runSpacing: 8,
                                          children: pageItems.map((cat) {
                                            final isSelected =
                                                cat.id == _selectedCategoryId;
                                            final shortLabel =
                                                _shortCategoryLabel(cat);
                                            return SizedBox(
                                              width: itemWidth,
                                              height: 74,
                                              child: InkWell(
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                                onTap: () => setState(
                                                  () => _selectedCategoryId =
                                                      cat.id,
                                                ),
                                                child: Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 4,
                                                    vertical: 7,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: isSelected
                                                        ? accent.primary
                                                        : colorScheme
                                                            .surfaceContainerLow,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      14,
                                                    ),
                                                    border: Border.all(
                                                      color: isSelected
                                                          ? (isDark
                                                              ? accent
                                                                  .darkAccent
                                                              : accent.deep)
                                                          : colorScheme
                                                              .outlineVariant
                                                              .withValues(
                                                                alpha: 0.55,
                                                              ),
                                                      width:
                                                          isSelected ? 1.8 : 1,
                                                    ),
                                                  ),
                                                  child: Column(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .center,
                                                    children: [
                                                      CategoryIconBadge(
                                                        iconKey: cat.iconKey,
                                                        color: cat.color,
                                                        size: 36,
                                                        showShadow: false,
                                                      ),
                                                      const SizedBox(height: 4),
                                                      Text(
                                                        shortLabel,
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        textAlign:
                                                            TextAlign.center,
                                                        style: theme.textTheme
                                                            .labelSmall
                                                            ?.copyWith(
                                                          fontWeight: isSelected
                                                              ? FontWeight.w800
                                                              : FontWeight.w600,
                                                          color: isSelected
                                                              ? accent.onPrimary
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
                                    );
                                  },
                                ),
                              ),
                              if (pageCount > 1) ...[
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: List.generate(pageCount, (i) {
                                    final active = i == _categoryPage;
                                    return GestureDetector(
                                      onTap: () {
                                        _categoryPageController.animateToPage(
                                          i,
                                          duration:
                                              const Duration(milliseconds: 220),
                                          curve: Curves.easeOutCubic,
                                        );
                                      },
                                      child: AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 180),
                                        margin: const EdgeInsets.symmetric(
                                          horizontal: 3.5,
                                        ),
                                        width: active ? 18 : 6,
                                        height: 6,
                                        decoration: BoxDecoration(
                                          color: active
                                              ? accent.adaptiveLabel(isDark)
                                              : colorScheme.outlineVariant,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                      ),
                                    );
                                  }),
                                ),
                              ],
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),

              // Panel Input & Keyboard Bawaan PayoCatet (Kalkulator + QWERTY seragam)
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
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Handle kecil ^ / v untuk buka-tutup keyboard
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(
                            () => _keypadExpanded = !_keypadExpanded,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 1),
                            child: Icon(
                              _keypadExpanded
                                  ? Icons.keyboard_arrow_down_rounded
                                  : Icons.keyboard_arrow_up_rounded,
                              size: 20,
                              color: isDark
                                  ? accent.darkAccent
                                  : accent.onPrimaryMuted,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),

                        // KOLOM 1 (KHUSUS NOMINAL Rp): Metode Bayar + Kotak Rp Terpisah
                        Row(
                          children: [
                            _CalcPillKey(
                              height: 44,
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
                            Expanded(
                              child: GestureDetector(
                                onTap: _switchToAmountMode,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 140),
                                  height: 44,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: digitKeyBg,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: _amountError != null
                                          ? colorScheme.error
                                          : (isAmountMode
                                              ? accent.adaptiveLabel(isDark)
                                              : Colors.transparent),
                                      width: isAmountMode ||
                                              _amountError != null
                                          ? 1.8
                                          : 1,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isAmountMode
                                              ? accent.activePillBg(isDark)
                                              : (isDark
                                                  ? Colors.white
                                                      .withValues(alpha: 0.12)
                                                  : accent.soft),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          'Rp',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w900,
                                            color: isAmountMode
                                                ? accent.activePillFg(isDark)
                                                : accent.adaptiveLabel(isDark),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: TextFormField(
                                          controller: _amountController,
                                          focusNode: _amountFocusNode,
                                          keyboardType: TextInputType.none,
                                          enableInteractiveSelection: false,
                                          textAlign: TextAlign.right,
                                          onTap: _switchToAmountMode,
                                          onChanged: _onAmountManualChanged,
                                          style: TextStyle(
                                            fontSize: 19,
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
                                              vertical: 9,
                                            ),
                                            border: InputBorder.none,
                                            enabledBorder: InputBorder.none,
                                            focusedBorder: InputBorder.none,
                                            hintStyle: TextStyle(
                                              fontSize: 19,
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
                            ),
                          ],
                        ),

                        const SizedBox(height: 6),

                        // KOLOM 2 (KHUSUS CATATAN SINGKAT): Terpisah jelas dari kolom Rp
                        GestureDetector(
                          onTap: _switchToNoteMode,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 140),
                            height: 42,
                            padding: const EdgeInsets.only(left: 12, right: 6),
                            decoration: BoxDecoration(
                              color: digitKeyBg,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isNoteMode
                                    ? accent.adaptiveLabel(isDark)
                                    : Colors.transparent,
                                width: isNoteMode ? 1.8 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.edit_note_rounded,
                                  size: 20,
                                  color: isNoteMode
                                      ? accent.adaptiveLabel(isDark)
                                      : colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextFormField(
                                    controller: _noteController,
                                    focusNode: _noteFocusNode,
                                    keyboardType: TextInputType.none,
                                    enableInteractiveSelection: false,
                                    maxLength: _maxNoteLength,
                                    onTap: _switchToNoteMode,
                                    onChanged: (_) => setState(() {}),
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: keyTextColor,
                                    ),
                                    decoration: InputDecoration(
                                      labelText: 'Catatan singkat (opsional)',
                                      floatingLabelBehavior:
                                          FloatingLabelBehavior.never,
                                      hintText: 'Tulis catatan singkat...',
                                      counterText: '',
                                      isDense: true,
                                      filled: false,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                        vertical: 9,
                                      ),
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      hintStyle: TextStyle(
                                        fontSize: 13,
                                        color: colorScheme.onSurfaceVariant
                                            .withValues(alpha: 0.72),
                                      ),
                                    ),
                                  ),
                                ),
                                if (_noteController.text.isNotEmpty)
                                  IconButton(
                                    tooltip: 'Hapus catatan',
                                    visualDensity: VisualDensity.compact,
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(
                                      minWidth: 30,
                                      minHeight: 30,
                                    ),
                                    onPressed: _onNoteClearTap,
                                    icon: Icon(
                                      Icons.close_rounded,
                                      size: 16,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  )
                                else
                                  Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: Text(
                                      isNoteMode ? 'ABC' : 'Ketik',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        color: isNoteMode
                                            ? accent.adaptiveAccent(isDark)
                                            : colorScheme.onSurfaceVariant
                                                .withValues(alpha: 0.6),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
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

                        if (_keypadExpanded) ...[
                          const SizedBox(height: 8),
                          if (isAmountMode)
                            _buildCalculatorKeypad(
                              selectedCategory: selectedCategory,
                              softKeyBg: softKeyBg,
                              digitKeyBg: digitKeyBg,
                              keyTextColor: keyTextColor,
                              isDark: isDark,
                            )
                          else
                            _buildNoteQwertyKeyboard(
                              softKeyBg: softKeyBg,
                              digitKeyBg: digitKeyBg,
                              keyTextColor: keyTextColor,
                              isDark: isDark,
                            ),
                        ] else ...[
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            height: 44,
                            child: FilledButton.icon(
                              key: const ValueKey('calc_confirm_key'),
                              onPressed: _isSaving ? null : _submit,
                              style: FilledButton.styleFrom(
                                backgroundColor:
                                    isDark ? accent.primary : accent.deep,
                                foregroundColor:
                                    isDark ? accent.onPrimary : accent.onDeep,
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
    );
  }

  Widget _buildCalculatorKeypad({
    required CategoryModel? selectedCategory,
    required Color softKeyBg,
    required Color digitKeyBg,
    required Color keyTextColor,
    required bool isDark,
  }) {
    const keyH = 40.0;
    const gap = 6.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Baris 1: Ikon Kategori | HARI INI | C | = / ✓
        Row(
          children: [
            Expanded(
              child: _CalcPillKey(
                height: keyH,
                backgroundColor: softKeyBg,
                onTap: () => setState(() => _keypadExpanded = !_keypadExpanded),
                child: selectedCategory != null
                    ? CategoryIconBadge(
                        iconKey: selectedCategory.iconKey,
                        color: selectedCategory.color,
                        size: 26,
                        showShadow: false,
                      )
                    : Icon(
                        Icons.category_rounded,
                        size: 20,
                        color: keyTextColor,
                      ),
              ),
            ),
            const SizedBox(width: gap),
            Expanded(
              child: _CalcPillKey(
                height: keyH,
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
            const SizedBox(width: gap),
            Expanded(
              child: _CalcPillKey(
                height: keyH,
                backgroundColor: softKeyBg,
                onTap: _onCalcClearTap,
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
            const SizedBox(width: gap),
            Expanded(
              child: _CalcPillKey(
                key: const ValueKey('calc_confirm_key'),
                height: keyH,
                backgroundColor: isDark
                    ? context.accent.primary
                    : context.accent.deep,
                onTap: _isSaving ? null : _handleConfirmKey,
                child: _isSaving
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: isDark
                              ? context.accent.onPrimary
                              : context.accent.onDeep,
                        ),
                      )
                    : _hasPendingExpression
                        ? Text(
                            '=',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w900,
                              color: isDark
                                  ? context.accent.onPrimary
                                  : context.accent.onDeep,
                            ),
                          )
                        : Icon(
                            Icons.check_rounded,
                            size: 23,
                            color: isDark
                                ? context.accent.onPrimary
                                : context.accent.onDeep,
                          ),
              ),
            ),
          ],
        ),
        const SizedBox(height: gap),

        // Baris 2: × | 7 | 8 | 9
        Row(
          children: [
            Expanded(
              child: _CalcPillKey(
                height: keyH,
                backgroundColor: softKeyBg,
                onTap: () => _onOperatorTap('×'),
                child: _calcLabel('×', keyTextColor, 19),
              ),
            ),
            const SizedBox(width: gap),
            Expanded(
              child: _CalcPillKey(
                height: keyH,
                backgroundColor: digitKeyBg,
                onTap: () => _onDigitTap('7'),
                child: _calcLabel('7', keyTextColor, 19),
              ),
            ),
            const SizedBox(width: gap),
            Expanded(
              child: _CalcPillKey(
                height: keyH,
                backgroundColor: digitKeyBg,
                onTap: () => _onDigitTap('8'),
                child: _calcLabel('8', keyTextColor, 19),
              ),
            ),
            const SizedBox(width: gap),
            Expanded(
              child: _CalcPillKey(
                height: keyH,
                backgroundColor: digitKeyBg,
                onTap: () => _onDigitTap('9'),
                child: _calcLabel('9', keyTextColor, 19),
              ),
            ),
          ],
        ),
        const SizedBox(height: gap),

        // Baris 3: ÷ | 4 | 5 | 6
        Row(
          children: [
            Expanded(
              child: _CalcPillKey(
                height: keyH,
                backgroundColor: softKeyBg,
                onTap: () => _onOperatorTap('÷'),
                child: _calcLabel('÷', keyTextColor, 19),
              ),
            ),
            const SizedBox(width: gap),
            Expanded(
              child: _CalcPillKey(
                height: keyH,
                backgroundColor: digitKeyBg,
                onTap: () => _onDigitTap('4'),
                child: _calcLabel('4', keyTextColor, 19),
              ),
            ),
            const SizedBox(width: gap),
            Expanded(
              child: _CalcPillKey(
                height: keyH,
                backgroundColor: digitKeyBg,
                onTap: () => _onDigitTap('5'),
                child: _calcLabel('5', keyTextColor, 19),
              ),
            ),
            const SizedBox(width: gap),
            Expanded(
              child: _CalcPillKey(
                height: keyH,
                backgroundColor: digitKeyBg,
                onTap: () => _onDigitTap('6'),
                child: _calcLabel('6', keyTextColor, 19),
              ),
            ),
          ],
        ),
        const SizedBox(height: gap),

        // Baris 4: - | 1 | 2 | 3
        Row(
          children: [
            Expanded(
              child: _CalcPillKey(
                height: keyH,
                backgroundColor: softKeyBg,
                onTap: () => _onOperatorTap('-'),
                child: _calcLabel('-', keyTextColor, 21),
              ),
            ),
            const SizedBox(width: gap),
            Expanded(
              child: _CalcPillKey(
                height: keyH,
                backgroundColor: digitKeyBg,
                onTap: () => _onDigitTap('1'),
                child: _calcLabel('1', keyTextColor, 19),
              ),
            ),
            const SizedBox(width: gap),
            Expanded(
              child: _CalcPillKey(
                height: keyH,
                backgroundColor: digitKeyBg,
                onTap: () => _onDigitTap('2'),
                child: _calcLabel('2', keyTextColor, 19),
              ),
            ),
            const SizedBox(width: gap),
            Expanded(
              child: _CalcPillKey(
                height: keyH,
                backgroundColor: digitKeyBg,
                onTap: () => _onDigitTap('3'),
                child: _calcLabel('3', keyTextColor, 19),
              ),
            ),
          ],
        ),
        const SizedBox(height: gap),

        // Baris 5: + | 000 | 0 | ⌫
        Row(
          children: [
            Expanded(
              child: _CalcPillKey(
                height: keyH,
                backgroundColor: softKeyBg,
                onTap: () => _onOperatorTap('+'),
                child: _calcLabel('+', keyTextColor, 20),
              ),
            ),
            const SizedBox(width: gap),
            Expanded(
              child: _CalcPillKey(
                height: keyH,
                backgroundColor: digitKeyBg,
                onTap: () => _onDigitTap('000'),
                child: _calcLabel('000', keyTextColor, 15.5),
              ),
            ),
            const SizedBox(width: gap),
            Expanded(
              child: _CalcPillKey(
                height: keyH,
                backgroundColor: digitKeyBg,
                onTap: () => _onDigitTap('0'),
                child: _calcLabel('0', keyTextColor, 19),
              ),
            ),
            const SizedBox(width: gap),
            Expanded(
              child: _CalcPillKey(
                key: const ValueKey('calc_backspace_key'),
                height: keyH,
                backgroundColor: softKeyBg,
                onTap: _onCalcBackspaceTap,
                onLongPress: _onCalcClearTap,
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: AppColors.expense.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.backspace_outlined,
                    size: 15,
                    color: isDark ? const Color(0xFFFCA5A5) : AppColors.expense,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildNoteQwertyKeyboard({
    required Color softKeyBg,
    required Color digitKeyBg,
    required Color keyTextColor,
    required bool isDark,
  }) {
    const keyH = 40.0;
    const rowGap = 6.0;
    const colGap = 4.5;

    final row1 = _isSymbolLayer
        ? _symbolRow1
        : _qwertyRow1
            .map((k) => _isShiftOn ? k.toUpperCase() : k)
            .toList(growable: false);
    final row2 = _isSymbolLayer
        ? _symbolRow2
        : _qwertyRow2
            .map((k) => _isShiftOn ? k.toUpperCase() : k)
            .toList(growable: false);
    final row3 = _isSymbolLayer
        ? _symbolRow3
        : _qwertyRow3
            .map((k) => _isShiftOn ? k.toUpperCase() : k)
            .toList(growable: false);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Baris Aksi (seragam dengan Baris 1 Kalkulator): Rp 123 | HARI INI | C | ✓ Simpan
        Row(
          children: [
            Expanded(
              child: _CalcPillKey(
                key: const ValueKey('switch_to_calc_key'),
                height: keyH,
                backgroundColor: softKeyBg,
                onTap: _switchToAmountMode,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.calculate_outlined,
                      size: 15,
                      color: keyTextColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Rp 123',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                        color: keyTextColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _CalcPillKey(
                height: keyH,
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
            const SizedBox(width: 6),
            Expanded(
              child: _CalcPillKey(
                height: keyH,
                backgroundColor: softKeyBg,
                onTap: _onNoteClearTap,
                child: Text(
                  'C',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: keyTextColor,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _CalcPillKey(
                key: const ValueKey('calc_confirm_key'),
                height: keyH,
                backgroundColor: isDark
                    ? context.accent.primary
                    : context.accent.deep,
                onTap: _isSaving ? null : _submit,
                child: _isSaving
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: isDark
                              ? context.accent.onPrimary
                              : context.accent.onDeep,
                        ),
                      )
                    : Icon(
                        Icons.check_rounded,
                        size: 23,
                        color: isDark
                            ? context.accent.onPrimary
                            : context.accent.onDeep,
                      ),
              ),
            ),
          ],
        ),
        const SizedBox(height: rowGap),

        // Baris QWERTY 1: Q W E R T Y U I O P (atau 1..0)
        Row(
          children: [
            for (var i = 0; i < row1.length; i++) ...[
              Expanded(
                child: _CalcPillKey(
                  height: keyH,
                  radius: 12,
                  backgroundColor: digitKeyBg,
                  onTap: () => _onNoteCharTap(row1[i]),
                  child: _calcLabel(row1[i], keyTextColor, 15.5),
                ),
              ),
              if (i < row1.length - 1) const SizedBox(width: colGap),
            ],
          ],
        ),
        const SizedBox(height: rowGap),

        // Baris QWERTY 2: A S D F G H J K L (sedikit menjorok ke tengah)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              for (var i = 0; i < row2.length; i++) ...[
                Expanded(
                  child: _CalcPillKey(
                    height: keyH,
                    radius: 12,
                    backgroundColor: digitKeyBg,
                    onTap: () => _onNoteCharTap(row2[i]),
                    child: _calcLabel(row2[i], keyTextColor, 15.5),
                  ),
                ),
                if (i < row2.length - 1) const SizedBox(width: colGap),
              ],
            ],
          ),
        ),
        const SizedBox(height: rowGap),

        // Baris QWERTY 3: ⇧ | Z X C V B N M | ⌫
        Row(
          children: [
            SizedBox(
              width: 42,
              child: _CalcPillKey(
                key: const ValueKey('note_shift_key'),
                height: keyH,
                radius: 12,
                backgroundColor: !_isSymbolLayer && _isShiftOn
                    ? (isDark ? context.accent.primary : context.accent.deep)
                    : softKeyBg,
                onTap: () => setState(() {
                  if (_isSymbolLayer) {
                    _isSymbolLayer = false;
                  } else {
                    _isShiftOn = !_isShiftOn;
                  }
                }),
                child: Icon(
                  Icons.arrow_upward_rounded,
                  size: 18,
                  color: !_isSymbolLayer && _isShiftOn
                      ? (isDark
                          ? context.accent.onPrimary
                          : context.accent.onDeep)
                      : keyTextColor,
                ),
              ),
            ),
            const SizedBox(width: 5),
            for (var i = 0; i < row3.length; i++) ...[
              Expanded(
                child: _CalcPillKey(
                  height: keyH,
                  radius: 12,
                  backgroundColor: digitKeyBg,
                  onTap: () => _onNoteCharTap(row3[i]),
                  child: _calcLabel(row3[i], keyTextColor, 15.5),
                ),
              ),
              if (i < row3.length - 1) const SizedBox(width: colGap),
            ],
            const SizedBox(width: 5),
            SizedBox(
              width: 44,
              child: _CalcPillKey(
                key: const ValueKey('note_backspace_key'),
                height: keyH,
                radius: 12,
                backgroundColor: softKeyBg,
                onTap: _onNoteBackspaceTap,
                onLongPress: _onNoteClearTap,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: AppColors.expense.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.backspace_outlined,
                    size: 14,
                    color: isDark ? const Color(0xFFFCA5A5) : AppColors.expense,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: rowGap),

        // Baris QWERTY 4: ?123 | Spasi | , | Selesai (kembali ke nominal)
        Row(
          children: [
            SizedBox(
              width: 58,
              child: _CalcPillKey(
                key: const ValueKey('note_symbol_toggle_key'),
                height: keyH,
                backgroundColor: softKeyBg,
                onTap: () => setState(() => _isSymbolLayer = !_isSymbolLayer),
                child: Text(
                  _isSymbolLayer ? 'ABC' : '?123',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: keyTextColor,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _CalcPillKey(
                key: const ValueKey('note_space_key'),
                height: keyH,
                backgroundColor: digitKeyBg,
                onTap: () => _onNoteCharTap(' '),
                child: Text(
                  'Spasi',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: keyTextColor.withValues(alpha: 0.72),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            SizedBox(
              width: 42,
              child: _CalcPillKey(
                height: keyH,
                backgroundColor: digitKeyBg,
                onTap: () => _onNoteCharTap('&'),
                child: _calcLabel('&', keyTextColor, 15.5),
              ),
            ),
            const SizedBox(width: 6),
            SizedBox(
              width: 68,
              child: _CalcPillKey(
                height: keyH,
                backgroundColor: softKeyBg,
                onTap: _switchToAmountMode,
                child: Text(
                  'Selesai',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: keyTextColor,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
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
    this.height = 40,
    this.width,
    this.radius = 999,
  });

  final Color backgroundColor;
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double height;
  final double? width;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(radius),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;
    final accent = context.accent;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? accent.activePillBg(isDark) : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: isSelected
                ? accent.activePillFg(isDark)
                : colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _ScanSourceOptionCard extends StatelessWidget {
  const _ScanSourceOptionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accentColor,
    required this.tintColor,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color accentColor;
  final Color tintColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Material(
      color: colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: colorScheme.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
          child: Column(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: tintColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: accentColor, size: 22),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
