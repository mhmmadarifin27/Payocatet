import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_theme_palette.dart';
import '../core/constants/payment_methods.dart';
import '../core/utils/formatters.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../models/transaction_type.dart';
import '../providers/finance_provider.dart';
import '../widgets/keyboard_inset_padding.dart';
import '../widgets/payocatet_brand.dart';
import '../widgets/transaction_tile.dart';
import 'transaction_detail_screen.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _handleDeleteWithUndo(
    BuildContext context,
    FinanceProvider provider,
    TransactionModel tx,
  ) async {
    await provider.deleteTransaction(tx.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Transaksi ${Formatters.rupiah(tx.amount)} dihapus'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          persist: false,
          action: SnackBarAction(
            label: 'Urungkan',
            onPressed: () => provider.saveTransaction(tx),
          ),
        ),
      );
  }

  Future<void> _openFilterSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _ActivityFilterSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;
    final accent = context.accent;
    final provider = context.watch<FinanceProvider>();
    final groups = provider.groupedTransactions;
    final activeFilterCount = provider.activeFilterCount;
    final hasActiveFilters = provider.hasActivityFilters;
    final netAmount = provider.filteredNetAmount;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: RefreshIndicator(
        color: AppColors.charcoalDark,
        backgroundColor: Colors.white,
        edgeOffset: MediaQuery.viewPaddingOf(context).top,
        onRefresh: () => provider.refresh(),
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            // Header Kuning Emas + Search Bar menyatu dengan tombol Filter
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        top: -1000,
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: ColoredBox(color: accent.primary),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: SafeArea(
                      bottom: false,
                      child: Column(
                        children: [
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Aktivitas',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: accent.onPrimary,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          // Kotak Pencarian + Tombol Filter di kanan (gaya referensi)
                          Container(
                            height: 48,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.darkSurface
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.06),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _searchController,
                                    onChanged: provider.setSearchQuery,
                                    decoration: InputDecoration(
                                      hintText: 'Cari catatan transaksi...',
                                      filled: false,
                                      prefixIcon: Icon(
                                        Icons.search_rounded,
                                        color: accent.adaptiveLabel(isDark),
                                      ),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 12,
                                      ),
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      suffixIcon:
                                          provider.searchQuery.isNotEmpty
                                              ? IconButton(
                                                  tooltip: 'Hapus pencarian',
                                                  icon: const Icon(
                                                    Icons.close_rounded,
                                                    size: 18,
                                                  ),
                                                  onPressed: () {
                                                    _searchController.clear();
                                                    provider.setSearchQuery('');
                                                  },
                                                )
                                              : null,
                                    ),
                                  ),
                                ),
                                Container(
                                  width: 1,
                                  height: 24,
                                  color: colorScheme.outlineVariant
                                      .withValues(alpha: 0.7),
                                ),
                                InkWell(
                                  borderRadius: const BorderRadius.horizontal(
                                    right: Radius.circular(14),
                                  ),
                                  onTap: () => _openFilterSheet(context),
                                  child: SizedBox(
                                    width: 52,
                                    height: 48,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        Icon(
                                          Icons.tune_rounded,
                                          size: 22,
                                          color: activeFilterCount > 0
                                              ? accent.adaptiveAccent(isDark)
                                              : (isDark
                                                  ? Colors.white
                                                  : AppColors.charcoalDark),
                                        ),
                                        if (activeFilterCount > 0)
                                          Positioned(
                                            top: 7,
                                            right: 9,
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 5,
                                                vertical: 1,
                                              ),
                                              decoration: BoxDecoration(
                                                color:
                                                    accent.activePillBg(isDark),
                                                shape: BoxShape.circle,
                                              ),
                                              child: Text(
                                                '$activeFilterCount',
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w900,
                                                  color: accent
                                                      .activePillFg(isDark),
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
                          ),
                        ],
                      ),
                    ),
                  ),
                    ],
                  ),
                  // Baris Pemilih Bulan (< Des 2026 >) tepat di atas strip "Bulan Ini"
                  Material(
                    color: colorScheme.surfaceContainerLowest,
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                          child: Row(
                            children: [
                              Text(
                                'Periode',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const Spacer(),
                              DarkMonthPill(
                                selectedMonth: provider.selectedMonth,
                                onPrevious: () => provider.changeMonth(-1),
                                onNext: () => provider.changeMonth(1),
                                outlinedInDark: true,
                              ),
                            ],
                          ),
                        ),
                        Divider(
                          height: 1,
                          indent: 16,
                          endIndent: 16,
                          color: colorScheme.outlineVariant
                              .withValues(alpha: 0.45),
                        ),
                        // Strip Ringkasan Periode & Total Bersih (Bulan Ini  -Rp543.000 >)
                        InkWell(
                          onTap: () => _openFilterSheet(context),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                  color: colorScheme.outlineVariant
                                      .withValues(alpha: 0.65),
                                ),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    provider.activityPeriodLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  Formatters.rupiah(netAmount, showSign: true),
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: netAmount > 0
                                        ? AppColors.income
                                        : (netAmount < 0
                                            ? accent.adaptiveLabel(isDark)
                                            : colorScheme.onSurfaceVariant),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    color: accent.primary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.chevron_right_rounded,
                                    size: 17,
                                    color: accent.onPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Strip Tag Filter Aktif (muncul hanya saat ada filter aktif)
                  if (activeFilterCount > 0) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (provider.selectedTypeFilter != null)
                            _ActiveFilterChip(
                              label: provider.selectedTypeFilter!.label,
                              onRemove: () => provider
                                  .setTypeFilter(provider.selectedTypeFilter),
                            ),
                          if (provider.activityDatePreset !=
                              ActivityDatePreset.selectedMonth)
                            _ActiveFilterChip(
                              label: provider.activityPeriodLabel,
                              onRemove: () => provider.applyActivityFilters(
                                typeFilter: provider.selectedTypeFilter,
                                categoryIds: provider.selectedCategoryIds,
                                paymentMethods: provider.selectedPaymentMethods,
                                datePreset: ActivityDatePreset.selectedMonth,
                              ),
                            ),
                          ...provider.selectedCategoryIds.map((id) {
                            final name = provider.categoryById(id)?.name ??
                                'Kategori';
                            return _ActiveFilterChip(
                              label: name.split(' ').first,
                              onRemove: () => provider.setCategoryFilter(id),
                            );
                          }),
                          ...provider.selectedPaymentMethods.map(
                            (method) => _ActiveFilterChip(
                              label: method,
                              onRemove: () =>
                                  provider.togglePaymentMethodFilter(method),
                            ),
                          ),
                          TextButton(
                            onPressed: () =>
                                provider.clearFilters(clearSearch: false),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              'Hapus semua',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                ],
              ),
            ),
            if (provider.isLoading || provider.isLoadingActivityFilter)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (groups.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        hasActiveFilters
                            ? Icons.filter_list_off_rounded
                            : Icons.receipt_long_rounded,
                        size: 52,
                        color: accent.adaptiveAccent(isDark),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        hasActiveFilters
                            ? 'Tidak ada transaksi cocok'
                            : 'Belum ada aktivitas',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        hasActiveFilters
                            ? 'Ubah kata kunci pencarian atau reset filter.'
                            : 'Ketuk tombol CATAT di tengah bawah untuk mencatat transaksi pertama kamu.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (hasActiveFilters) ...[
                        const SizedBox(height: 14),
                        OutlinedButton(
                          onPressed: () {
                            _searchController.clear();
                            provider.clearFilters();
                          },
                          child: const Text('Reset Filter'),
                        ),
                      ],
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 36),
                sliver: SliverList.separated(
                  itemCount: groups.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 14),
                  itemBuilder: (context, index) {
                    final group = groups[index];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 6,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  Formatters.groupDateHeader(group.date),
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              if (group.incomeTotal > 0) ...[
                                Text(
                                  '+${Formatters.rupiah(group.incomeTotal)}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: AppColors.income,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (group.expenseTotal > 0)
                                  const SizedBox(width: 8),
                              ],
                              if (group.expenseTotal > 0)
                                Text(
                                  '-${Formatters.rupiah(group.expenseTotal)}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Container(
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: colorScheme.outlineVariant
                                  .withValues(alpha: 0.65),
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              for (var i = 0; i < group.items.length; i++) ...[
                                TransactionTile(
                                  transaction: group.items[i],
                                  category: provider
                                      .categoryById(group.items[i].categoryId),
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => TransactionDetailScreen(
                                        transactionId: group.items[i].id,
                                        initialTransaction: group.items[i],
                                      ),
                                    ),
                                  ),
                                  onDismissed: () => _handleDeleteWithUndo(
                                    context,
                                    provider,
                                    group.items[i],
                                  ),
                                ),
                                if (i < group.items.length - 1)
                                  Divider(
                                    height: 1,
                                    indent: 68,
                                    endIndent: 14,
                                    color: colorScheme.outlineVariant
                                        .withValues(alpha: 0.45),
                                  ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            const SliverToBoxAdapter(child: KeyboardInsetSpacer()),
          ],
        ),
      ),
    );
  }
}

class _ActiveFilterChip extends StatelessWidget {
  const _ActiveFilterChip({
    required this.label,
    required this.onRemove,
  });

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = context.accent;
    final fg = accent.activePillFg(isDark);
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 5, 6, 5),
      decoration: BoxDecoration(
        color: accent.activePillBg(isDark),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: onRemove,
            child: Icon(
              Icons.close_rounded,
              size: 14,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet "Filter Aktivitas" bergaya modern (Tipe, Kategori, Tanggal,
/// Metode Pembayaran) dengan tombol aksi HAPUS & TERAPKAN di bagian bawah.
class _ActivityFilterSheet extends StatefulWidget {
  const _ActivityFilterSheet();

  @override
  State<_ActivityFilterSheet> createState() => _ActivityFilterSheetState();
}

class _ActivityFilterSheetState extends State<_ActivityFilterSheet> {
  TransactionType? _type;
  late Set<String> _categoryIds;
  late Set<String> _paymentMethods;
  late ActivityDatePreset _datePreset;
  DateTime? _customStart;
  DateTime? _customEnd;
  bool _showAllCategories = false;

  @override
  void initState() {
    super.initState();
    final provider = context.read<FinanceProvider>();
    _type = provider.selectedTypeFilter;
    _categoryIds = Set<String>.from(provider.selectedCategoryIds);
    _paymentMethods = Set<String>.from(provider.selectedPaymentMethods);
    _datePreset = provider.activityDatePreset;
    _customStart = provider.customStartDate;
    _customEnd = provider.customEndDate;
  }

  bool get _hasAnyDraftFilter =>
      _type != null ||
      _categoryIds.isNotEmpty ||
      _paymentMethods.isNotEmpty ||
      _datePreset != ActivityDatePreset.selectedMonth;

  void _resetDraft() {
    setState(() {
      _type = null;
      _categoryIds.clear();
      _paymentMethods.clear();
      _datePreset = ActivityDatePreset.selectedMonth;
      _customStart = null;
      _customEnd = null;
    });
  }

  Future<void> _pickCustomDateRange() async {
    final now = DateTime.now();
    final initialStart = _customStart ?? now.subtract(const Duration(days: 6));
    final initialEnd = _customEnd ?? now;
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5, 1, 1),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: DateTimeRange(
        start: initialStart.isAfter(initialEnd) ? initialEnd : initialStart,
        end: initialEnd,
      ),
      helpText: 'Pilih Rentang Tanggal',
      saveText: 'Pilih',
    );
    if (picked != null && mounted) {
      setState(() {
        _datePreset = ActivityDatePreset.customRange;
        _customStart = picked.start;
        _customEnd = picked.end;
      });
    }
  }

  Future<void> _apply() async {
    final provider = context.read<FinanceProvider>();
    Navigator.of(context).pop();
    await provider.applyActivityFilters(
      typeFilter: _type,
      categoryIds: _categoryIds,
      paymentMethods: _paymentMethods,
      datePreset: _datePreset,
      customStartDate: _customStart,
      customEndDate: _customEnd,
    );
  }

  IconData _paymentIcon(String method) {
    final lower = method.toLowerCase();
    if (lower.contains('qris') || lower.contains('wallet')) {
      return Icons.qr_code_2_rounded;
    }
    if (lower.contains('transfer')) {
      return Icons.account_balance_outlined;
    }
    return Icons.payments_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;
    final provider = context.watch<FinanceProvider>();

    final List<CategoryModel> availableCategories =
        provider.activeCategories(type: _type);
    final visibleCategories = _showAllCategories
        ? availableCategories
        : availableCategories.take(6).toList(growable: false);
    final hasHiddenCategories = availableCategories.length > 6;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header Sheet: Judul di tengah + tombol tutup X di kanan
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 10),
            child: Row(
              children: [
                const SizedBox(width: 40),
                Expanded(
                  child: Text(
                    'Filter Aktivitas',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Tutup',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          Divider(
            height: 1,
            color: colorScheme.outlineVariant.withValues(alpha: 0.65),
          ),

          // Isi Filter yang bisa di-scroll
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Tipe Transaksi
                  Text(
                    'Tipe',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _SheetOptionPill(
                        label: 'Pengeluaran',
                        isSelected: _type == TransactionType.expense,
                        onTap: () => setState(() {
                          _type = _type == TransactionType.expense
                              ? null
                              : TransactionType.expense;
                          _categoryIds = _categoryIds.where((id) {
                            final c = provider.categoryById(id);
                            return _type == null || c == null || c.type == _type;
                          }).toSet();
                        }),
                      ),
                      _SheetOptionPill(
                        label: 'Pemasukan',
                        isSelected: _type == TransactionType.income,
                        onTap: () => setState(() {
                          _type = _type == TransactionType.income
                              ? null
                              : TransactionType.income;
                          _categoryIds = _categoryIds.where((id) {
                            final c = provider.categoryById(id);
                            return _type == null || c == null || c.type == _type;
                          }).toSet();
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // 2. Kategori + toggle Lihat semua
                  Text(
                    'Kategori',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: visibleCategories.map((cat) {
                      final selected = _categoryIds.contains(cat.id);
                      return _SheetOptionPill(
                        label: cat.name,
                        isSelected: selected,
                        onTap: () => setState(() {
                          if (selected) {
                            _categoryIds.remove(cat.id);
                          } else {
                            _categoryIds.add(cat.id);
                          }
                        }),
                      );
                    }).toList(),
                  ),
                  if (hasHiddenCategories) ...[
                    const SizedBox(height: 10),
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => setState(
                        () => _showAllCategories = !_showAllCategories,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 2,
                          vertical: 4,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _showAllCategories
                                  ? 'Tampilkan lebih sedikit'
                                  : 'Lihat semua',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: context.accent.adaptiveAccent(isDark),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              _showAllCategories
                                  ? Icons.keyboard_arrow_up_rounded
                                  : Icons.keyboard_arrow_down_rounded,
                              size: 18,
                              color: context.accent.adaptiveAccent(isDark),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),

                  // 3. Tanggal + Pilih tanggal kustom
                  Text(
                    'Tanggal',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _SheetOptionPill(
                        label: 'Seminggu ini',
                        isSelected:
                            _datePreset == ActivityDatePreset.thisWeek,
                        onTap: () => setState(() {
                          _datePreset =
                              _datePreset == ActivityDatePreset.thisWeek
                                  ? ActivityDatePreset.selectedMonth
                                  : ActivityDatePreset.thisWeek;
                        }),
                      ),
                      _SheetOptionPill(
                        label: '1 bulan lalu',
                        isSelected:
                            _datePreset == ActivityDatePreset.lastMonth,
                        onTap: () => setState(() {
                          _datePreset =
                              _datePreset == ActivityDatePreset.lastMonth
                                  ? ActivityDatePreset.selectedMonth
                                  : ActivityDatePreset.lastMonth;
                        }),
                      ),
                      _SheetOptionPill(
                        label: '3 bulan lalu',
                        isSelected:
                            _datePreset == ActivityDatePreset.last3Months,
                        onTap: () => setState(() {
                          _datePreset =
                              _datePreset == ActivityDatePreset.last3Months
                                  ? ActivityDatePreset.selectedMonth
                                  : ActivityDatePreset.last3Months;
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: _pickCustomDateRange,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 2,
                        vertical: 6,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _datePreset == ActivityDatePreset.customRange &&
                                    _customStart != null &&
                                    _customEnd != null
                                ? '${Formatters.shortDateId(_customStart!)} - ${Formatters.shortDateId(_customEnd!)}'
                                : 'Pilih tanggal',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: context.accent.adaptiveAccent(isDark),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            Icons.calendar_month_outlined,
                            size: 18,
                            color: context.accent.adaptiveAccent(isDark),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),

                  // 4. Metode Pembayaran (dengan ikon seperti referensi)
                  Text(
                    'Metode Pembayaran',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: PaymentMethods.all.map((method) {
                      final selected = _paymentMethods.contains(method);
                      return _SheetOptionPill(
                        label: method,
                        icon: _paymentIcon(method),
                        isSelected: selected,
                        onTap: () => setState(() {
                          if (selected) {
                            _paymentMethods.remove(method);
                          } else {
                            _paymentMethods.add(method);
                          }
                        }),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),

          // Tombol Bawah Tetap: HAPUS & TERAPKAN
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerLowest,
              border: Border(
                top: BorderSide(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.65),
                ),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _hasAnyDraftFilter ? _resetDraft : null,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'HAPUS',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _apply,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'TERAPKAN',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetOptionPill extends StatelessWidget {
  const _SheetOptionPill({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final IconData? icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;
    final accent = context.accent;

    final bgColor = isSelected
        ? accent.activePillBg(isDark)
        : colorScheme.surfaceContainerLowest;
    final fgColor =
        isSelected ? accent.activePillFg(isDark) : colorScheme.onSurface;
    final borderColor =
        isSelected ? accent.activePillBg(isDark) : colorScheme.outlineVariant;

    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: borderColor, width: isSelected ? 1.4 : 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 16,
                color: isSelected
                    ? accent.activePillFg(isDark)
                    : accent.adaptiveAccent(isDark),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: fgColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
