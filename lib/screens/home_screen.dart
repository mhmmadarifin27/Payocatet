import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/utils/formatters.dart';
import '../models/category_model.dart';
import '../models/savings_entry_model.dart';
import '../models/savings_goal_model.dart';
import '../models/transaction_model.dart';
import '../models/transaction_type.dart';
import '../providers/finance_provider.dart';
import '../widgets/budget_dialog.dart';
import '../widgets/category_icon_badge.dart';
import '../widgets/payocatet_brand.dart';
import '../widgets/transaction_form_sheet.dart';
import '../widgets/transaction_tile.dart';
import 'categories_screen.dart';
import 'recurring_screen.dart';
import 'savings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.onOpenActivity,
  });

  final VoidCallback onOpenActivity;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _hideAmounts = false;

  Future<void> _openBudgetDialog(
    BuildContext context,
    FinanceProvider provider,
  ) async {
    final result = await showBudgetDialog(
      context,
      initialBudget: provider.monthlyBudget,
    );
    if (result != null && context.mounted) {
      await provider.updateMonthlyBudget(result);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                result > 0
                    ? 'Budget bulanan diatur ke ${Formatters.rupiah(result)}'
                    : 'Batas budget bulanan dinonaktifkan',
              ),
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    }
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
          action: SnackBarAction(
            label: 'Urungkan',
            onPressed: () => provider.saveTransaction(tx),
          ),
        ),
      );
  }

  Future<void> _handleRefresh(FinanceProvider provider) async {
    final generated = await provider.refresh();
    if (!mounted) return;
    if (generated > 0) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('$generated transaksi rutin otomatis dicatat'),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;
    final provider = context.watch<FinanceProvider>();

    final expenseCategories =
        provider.activeCategories(type: TransactionType.expense);
    final quickCategories = expenseCategories.take(7).toList(growable: false);

    final todayKey = Formatters.dateOnly(DateTime.now());
    final todayTxs = provider.monthTransactions
        .where((t) => Formatters.dateOnly(t.date) == todayKey)
        .toList(growable: false);
    final previewTxs = todayTxs.isNotEmpty
        ? todayTxs.take(4).toList(growable: false)
        : provider.monthTransactions.take(4).toList(growable: false);
    final isShowingToday = todayTxs.isNotEmpty;

    return Scaffold(
      body: RefreshIndicator(
        color: AppColors.charcoalDark,
        backgroundColor: AppColors.goldenYellow,
        onRefresh: () => _handleRefresh(provider),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            // Header Kuning Emas + Grid 8 Kategori Mengambang
            SliverToBoxAdapter(
              child: Stack(
                children: [
                  Container(
                    height: 248,
                    decoration: const BoxDecoration(
                      color: AppColors.goldenYellow,
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(28),
                      ),
                    ),
                  ),
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Baris atas: Logo + Saldo (Pemasukan - Pengeluaran) + Eye + Pil Bulan Gelap
                          Row(
                            children: [
                              const PayoCatetLogo(
                                size: 36,
                                borderRadius: 10,
                                showShadow: false,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => setState(
                                    () => _hideAmounts = !_hideAmounts,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Saldo',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          height: 1.0,
                                          color: AppColors.charcoalDark
                                              .withValues(alpha: 0.72),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              _hideAmounts
                                                  ? 'Rp •••••••'
                                                  : Formatters.rupiah(
                                                      provider.netBalanceMonth,
                                                    ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 20,
                                                fontWeight: FontWeight.w900,
                                                height: 1.15,
                                                color: AppColors.charcoalDark,
                                                letterSpacing: -0.4,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Icon(
                                            _hideAmounts
                                                ? Icons.visibility_outlined
                                                : Icons.visibility_off_outlined,
                                            size: 18,
                                            color: AppColors.charcoalDark
                                                .withValues(alpha: 0.72),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              DarkMonthPill(
                                selectedMonth: provider.selectedMonth,
                                onPrevious: () => provider.changeMonth(-1),
                                onNext: () => provider.changeMonth(1),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          // Strip ringkas Pemasukan & Pengeluaran
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              _HeaderMiniTag(
                                icon: Icons.arrow_downward_rounded,
                                label: _hideAmounts
                                    ? 'Masuk •••'
                                    : 'Masuk ${Formatters.compactRupiah(provider.totalIncomeMonth)}',
                              ),
                              _HeaderMiniTag(
                                icon: Icons.arrow_upward_rounded,
                                label: _hideAmounts
                                    ? 'Keluar •••'
                                    : 'Keluar ${Formatters.compactRupiah(provider.totalExpenseMonth)}',
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          // 4 Aksi Cepat: Catat, Rutin, Kategori, Budget
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _QuickActionButton(
                                icon: Icons.add_box_outlined,
                                label: 'Catat',
                                onTap: () => showTransactionFormSheet(context),
                              ),
                              _QuickActionButton(
                                icon: Icons.autorenew_rounded,
                                label: 'Rutin',
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const RecurringScreen(),
                                  ),
                                ),
                              ),
                              _QuickActionButton(
                                icon: Icons.grid_view_rounded,
                                label: 'Kategori',
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const CategoriesScreen(),
                                  ),
                                ),
                              ),
                              _QuickActionButton(
                                icon: Icons.account_balance_wallet_outlined,
                                label: 'Budget',
                                onTap: () =>
                                    _openBudgetDialog(context, provider),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          // Kartu Putih Mengambang: Grid 8 Tombol (7 kategori aktif + Lihat Semua)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerLowest,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: colorScheme.outlineVariant
                                    .withValues(alpha: isDark ? 0.25 : 0.7),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black
                                      .withValues(alpha: isDark ? 0.25 : 0.06),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final tileW = constraints.maxWidth / 4;
                                return Wrap(
                                  runSpacing: 14,
                                  children: [
                                    ...quickCategories.map(
                                      (cat) => SizedBox(
                                        width: tileW,
                                        child: _CategoryQuickTile(
                                          category: cat,
                                          onTap: () => showTransactionFormSheet(
                                            context,
                                            initialType:
                                                TransactionType.expense,
                                            initialCategoryId: cat.id,
                                          ),
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      width: tileW,
                                      child: _SeeAllCategoryTile(
                                        onTap: () => Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                const CategoriesScreen(),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Bagian Transaksi Hari Ini / Terbaru
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Text(
                          isShowingToday
                              ? 'Transaksi Hari Ini'
                              : 'Transaksi Terbaru',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: widget.onOpenActivity,
                          style: TextButton.styleFrom(
                            foregroundColor: isDark
                                ? AppColors.goldenYellow
                                : AppColors.charcoalDark,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            'Lihat Semua',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (provider.isLoading)
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Center(child: CircularProgressIndicator()),
                      )
                    else if (previewTxs.isEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 26,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: colorScheme.outlineVariant
                                .withValues(alpha: 0.6),
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.receipt_long_rounded,
                              size: 36,
                              color: AppColors.goldenYellowDeep,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Belum ada transaksi bulan ini',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Ketuk kategori di atas atau tombol CATAT di bawah untuk mulai mencatat.',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Container(
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: colorScheme.outlineVariant
                                .withValues(alpha: 0.6),
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            for (var i = 0; i < previewTxs.length; i++) ...[
                              TransactionTile(
                                transaction: previewTxs[i],
                                category: provider
                                    .categoryById(previewTxs[i].categoryId),
                                hideAmount: _hideAmounts,
                                onTap: () => showTransactionFormSheet(
                                  context,
                                  initialTransaction: previewTxs[i],
                                ),
                                onDismissed: () => _handleDeleteWithUndo(
                                  context,
                                  provider,
                                  previewTxs[i],
                                ),
                              ),
                              if (i < previewTxs.length - 1)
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
                    const SizedBox(height: 16),
                    // Kartu Ringkasan Tabungan Saya (Celengan Target)
                    _SavingsSummaryCard(
                      goals: provider.savingsGoals,
                      totalSaved: provider.totalSavingsAmount,
                      hideAmounts: _hideAmounts,
                      onOpenSavings: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const SavingsScreen(),
                        ),
                      ),
                      onQuickDeposit: (goal) => showSavingsEntrySheet(
                        context,
                        goal: goal,
                        initialType: SavingsEntryType.deposit,
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Kartu Sisa Budget Gelap Charcoal (#18181B) sesuai Layar 2 PDF
                    _DarkBudgetCard(
                      totalExpense: provider.totalExpenseMonth,
                      monthlyBudget: provider.monthlyBudget,
                      hideAmounts: _hideAmounts,
                      onTap: () => _openBudgetDialog(context, provider),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderMiniTag extends StatelessWidget {
  const _HeaderMiniTag({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.charcoalDark.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.charcoalDark),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppColors.charcoalDark,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: SizedBox(
        width: 72,
        child: Column(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: AppColors.charcoalDark.withValues(alpha: 0.8),
                  width: 1.4,
                ),
              ),
              child: Icon(icon, size: 22, color: AppColors.charcoalDark),
            ),
            const SizedBox(height: 5),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.charcoalDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryQuickTile extends StatelessWidget {
  const _CategoryQuickTile({
    required this.category,
    required this.onTap,
  });

  final CategoryModel category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final shortLabel = category.name.split(' ').first;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CategoryIconBadge(
              iconKey: category.iconKey,
              color: category.color,
              size: 48,
              isCircular: false,
            ),
            const SizedBox(height: 6),
            Text(
              shortLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SeeAllCategoryTile extends StatelessWidget {
  const _SeeAllCategoryTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SeeAllCategoryBadge(
              size: 48,
              isCircular: false,
            ),
            const SizedBox(height: 6),
            Text(
              'Lihat Semua',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SavingsSummaryCard extends StatelessWidget {
  const _SavingsSummaryCard({
    required this.goals,
    required this.totalSaved,
    required this.hideAmounts,
    required this.onOpenSavings,
    required this.onQuickDeposit,
  });

  final List<SavingsGoalModel> goals;
  final int totalSaved;
  final bool hideAmounts;
  final VoidCallback onOpenSavings;
  final ValueChanged<SavingsGoalModel> onQuickDeposit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;
    final featuredGoal = goals.isEmpty
        ? null
        : goals.firstWhere(
            (g) => !g.isCompleted,
            orElse: () => goals.first,
          );

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.72),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpenSavings,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const CategoryIconBadge(
                    iconKey: 'savings',
                    color: AppColors.income,
                    size: 46,
                    isCircular: false,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tabungan Saya',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          goals.isEmpty
                              ? 'Sisihkan sisa uang harian ke target impian'
                              : (hideAmounts
                                  ? 'Rp ••••••• • ${goals.length} target'
                                  : '${Formatters.rupiah(totalSaved)} • ${goals.length} target'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: goals.isEmpty
                                ? colorScheme.onSurfaceVariant
                                : (isDark
                                    ? AppColors.goldenYellow
                                    : AppColors.charcoalDark),
                            fontWeight: goals.isEmpty
                                ? FontWeight.w500
                                : FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: goals.isEmpty
                          ? AppColors.goldenYellow
                          : (isDark
                              ? AppColors.goldenYellow.withValues(alpha: 0.16)
                              : AppColors.softCream),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      goals.isEmpty ? 'Mulai' : 'Kelola',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: goals.isEmpty
                            ? AppColors.charcoalDark
                            : (isDark
                                ? AppColors.goldenYellow
                                : AppColors.charcoalDark),
                      ),
                    ),
                  ),
                ],
              ),
              if (featuredGoal != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              featuredGoal.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${featuredGoal.progressPercent}%',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: featuredGoal.isCompleted
                                  ? AppColors.income
                                  : featuredGoal.color,
                            ),
                          ),
                          const SizedBox(width: 8),
                          InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: () => onQuickDeposit(featuredGoal),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.goldenYellow,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Text(
                                '+ Setor',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.charcoalDark,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: featuredGoal.progressRatio,
                          minHeight: 6,
                          backgroundColor: colorScheme.surfaceContainerHighest,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            featuredGoal.isCompleted
                                ? AppColors.income
                                : featuredGoal.color,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DarkBudgetCard extends StatelessWidget {
  const _DarkBudgetCard({
    required this.totalExpense,
    required this.monthlyBudget,
    required this.hideAmounts,
    required this.onTap,
  });

  final int totalExpense;
  final int monthlyBudget;
  final bool hideAmounts;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasBudget = monthlyBudget > 0;
    final rawRatio = hasBudget ? totalExpense / monthlyBudget : 0.0;
    final clampedRatio = rawRatio.clamp(0.0, 1.0);
    final percentInt = (rawRatio * 100).round();
    final remaining = monthlyBudget - totalExpense;
    final barColor = AppColors.budgetProgressColor(rawRatio);

    return Material(
      color: AppColors.charcoalDark,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Column(
            children: [
              Text(
                'Sisa Budget Bulan Ini',
                style: TextStyle(
                  fontSize: 12.5,
                  color: Colors.white.withValues(alpha: 0.72),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                hasBudget
                    ? (hideAmounts
                        ? 'Rp •••••••'
                        : Formatters.rupiah(remaining))
                    : 'Atur Budget Bulanan',
                style: TextStyle(
                  fontSize: hasBudget ? 24 : 18,
                  fontWeight: FontWeight.w900,
                  color: remaining < 0 && hasBudget
                      ? const Color(0xFFFCA5A5)
                      : Colors.white,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: hasBudget ? clampedRatio : 0.0,
                  minHeight: 8,
                  backgroundColor: Colors.white.withValues(alpha: 0.16),
                  valueColor: AlwaysStoppedAnimation<Color>(barColor),
                ),
              ),
              const SizedBox(height: 8),
              Text.rich(
                hasBudget
                    ? TextSpan(
                        children: [
                          TextSpan(
                            text: '$percentInt% terpakai',
                            style: TextStyle(
                              color: barColor,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          TextSpan(
                            text: hideAmounts
                                ? ' dari batas bulanan'
                                : ' dari ${Formatters.rupiah(monthlyBudget)}',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.75),
                            ),
                          ),
                        ],
                      )
                    : TextSpan(
                        text: 'Ketuk untuk menentukan batas pengeluaran bulanan',
                        style: TextStyle(
                          color: AppColors.goldenYellow.withValues(alpha: 0.9),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                style: const TextStyle(fontSize: 12.5),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
