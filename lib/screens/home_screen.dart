import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/utils/formatters.dart';
import '../models/transaction_model.dart';
import '../models/transaction_type.dart';
import '../providers/auth_provider.dart';
import '../providers/finance_provider.dart';
import '../widgets/budget_dialog.dart';
import '../widgets/month_selector_bar.dart';
import '../widgets/summary_cashflow_card.dart';
import '../widgets/transaction_form_sheet.dart';
import '../widgets/transaction_tile.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showBudgetDialog(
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
    final colorScheme = theme.colorScheme;
    final provider = context.watch<FinanceProvider>();
    final groups = provider.groupedTransactions;
    final activeCats =
        provider.activeCategories(type: provider.selectedTypeFilter);
    final hasActiveFilters = provider.searchQuery.isNotEmpty ||
        provider.selectedCategoryId != null ||
        provider.selectedTypeFilter != null;

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLow,
      appBar: AppBar(
        backgroundColor: colorScheme.surfaceContainerLow,
        scrolledUnderElevation: 1,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.account_balance_wallet_rounded,
                size: 19,
                color: colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PayoCatet',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'Halo, ${provider.profile.name.split(' ').first}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Builder(
              builder: (context) {
                final isCloud = context.watch<AuthProvider>().isCloudEnabled;
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: isCloud
                        ? AppColors.income.withValues(alpha: 0.14)
                        : colorScheme.secondaryContainer.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isCloud
                            ? Icons.cloud_done_rounded
                            : Icons.offline_bolt_rounded,
                        size: 14,
                        color: isCloud
                            ? AppColors.income
                            : colorScheme.onSecondaryContainer,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isCloud ? 'Cloud Sync' : 'Mode Lokal',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: isCloud
                              ? AppColors.income
                              : colorScheme.onSecondaryContainer,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _handleRefresh(provider),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    MonthSelectorBar(
                      selectedMonth: provider.selectedMonth,
                      onPrevious: () => provider.changeMonth(-1),
                      onNext: () => provider.changeMonth(1),
                    ),
                    const SizedBox(height: 14),
                    SummaryCashflowCard(
                      totalIncome: provider.totalIncomeMonth,
                      totalExpense: provider.totalExpenseMonth,
                      todayExpense: provider.todayExpense,
                      monthlyBudget: provider.monthlyBudget,
                      onBudgetTap: () => _showBudgetDialog(context, provider),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _searchController,
                      onChanged: provider.setSearchQuery,
                      decoration: InputDecoration(
                        hintText: 'Cari catatan, kategori, atau metode bayar...',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: provider.searchQuery.isNotEmpty
                            ? IconButton(
                                tooltip: 'Hapus pencarian',
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () {
                                  _searchController.clear();
                                  provider.setSearchQuery('');
                                },
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 38,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          FilterChip(
                            label: const Text('Semua'),
                            selected: provider.selectedTypeFilter == null &&
                                provider.selectedCategoryId == null,
                            onSelected: (_) {
                              _searchController.clear();
                              provider.clearFilters();
                            },
                          ),
                          const SizedBox(width: 8),
                          FilterChip(
                            label: const Text('Pengeluaran'),
                            selected: provider.selectedTypeFilter ==
                                TransactionType.expense,
                            onSelected: (_) => provider
                                .setTypeFilter(TransactionType.expense),
                          ),
                          const SizedBox(width: 8),
                          FilterChip(
                            label: const Text('Pemasukan'),
                            selected: provider.selectedTypeFilter ==
                                TransactionType.income,
                            onSelected: (_) =>
                                provider.setTypeFilter(TransactionType.income),
                          ),
                          const SizedBox(width: 8),
                          ...activeCats.map((cat) {
                            final selected =
                                provider.selectedCategoryId == cat.id;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                avatar: Icon(
                                  cat.icon,
                                  size: 16,
                                  color: cat.color,
                                ),
                                label: Text(cat.name),
                                selected: selected,
                                onSelected: (_) =>
                                    provider.setCategoryFilter(cat.id),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
            if (provider.isLoading)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (provider.errorMessage != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _ErrorState(
                  message: provider.errorMessage!,
                  onRetry: () => provider.refresh(),
                ),
              )
            else if (groups.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _EmptyTransactionsState(
                  hasActiveFilters: hasActiveFilters,
                  onResetFilters: () {
                    _searchController.clear();
                    provider.clearFilters();
                  },
                  onAddTap: () => showTransactionFormSheet(context),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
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
                                    color: colorScheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w700,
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
                                    color: AppColors.expense,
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
                                  .withValues(alpha: 0.55),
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
                                  onTap: () => showTransactionFormSheet(
                                    context,
                                    initialTransaction: group.items[i],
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
                                    thickness: 1,
                                    indent: 70,
                                    endIndent: 14,
                                    color: colorScheme.outlineVariant
                                        .withValues(alpha: 0.4),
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
          ],
        ),
      ),
    );
  }
}

class _EmptyTransactionsState extends StatelessWidget {
  const _EmptyTransactionsState({
    required this.hasActiveFilters,
    required this.onResetFilters,
    required this.onAddTap,
  });

  final bool hasActiveFilters;
  final VoidCallback onResetFilters;
  final VoidCallback onAddTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 24, 32, 100),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer.withValues(alpha: 0.5),
              shape: BoxShape.circle,
            ),
            child: Icon(
              hasActiveFilters
                  ? Icons.filter_list_off_rounded
                  : Icons.receipt_long_rounded,
              size: 34,
              color: colorScheme.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            hasActiveFilters
                ? 'Tidak ada transaksi yang cocok'
                : 'Belum ada transaksi bulan ini',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasActiveFilters
                ? 'Coba ubah kata kunci pencarian atau reset filter kategori.'
                : 'Ketuk tombol + di bawah untuk mencatat pemasukan atau pengeluaran dalam hitungan detik.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          if (hasActiveFilters)
            OutlinedButton.icon(
              onPressed: onResetFilters,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Reset Filter'),
            )
          else
            FilledButton.icon(
              onPressed: onAddTap,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Catat Sekarang'),
            ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.cloud_off_rounded,
            size: 48,
            color: theme.colorScheme.error,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }
}
