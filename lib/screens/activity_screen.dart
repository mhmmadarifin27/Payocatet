import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/utils/formatters.dart';
import '../models/transaction_model.dart';
import '../models/transaction_type.dart';
import '../providers/finance_provider.dart';
import '../widgets/payocatet_brand.dart';
import '../widgets/transaction_form_sheet.dart';
import '../widgets/transaction_tile.dart';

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
          action: SnackBarAction(
            label: 'Urungkan',
            onPressed: () => provider.saveTransaction(tx),
          ),
        ),
      );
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
      body: RefreshIndicator(
        color: AppColors.charcoalDark,
        backgroundColor: AppColors.goldenYellow,
        onRefresh: () => provider.refresh(),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            // Header Kuning Emas + Pil Bulan Gelap + Search Bar
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    color: AppColors.goldenYellow,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: SafeArea(
                      bottom: false,
                      child: Column(
                        children: [
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              const Text(
                                'Aktivitas',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.charcoalDark,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const Spacer(),
                              DarkMonthPill(
                                selectedMonth: provider.selectedMonth,
                                onPrevious: () => provider.changeMonth(-1),
                                onNext: () => provider.changeMonth(1),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _searchController,
                            onChanged: provider.setSearchQuery,
                            decoration: InputDecoration(
                              hintText: 'Cari catatan transaksi...',
                              prefixIcon: const Icon(Icons.search_rounded),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(999),
                                borderSide: BorderSide.none,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(999),
                                borderSide: BorderSide.none,
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(999),
                                borderSide: const BorderSide(
                                  color: AppColors.charcoalDark,
                                  width: 1.5,
                                ),
                              ),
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
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Filter Chips bergaya Pil Charcoal Dark saat aktif
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        _ActivityFilterPill(
                          label: 'Semua',
                          isSelected: provider.selectedTypeFilter == null &&
                              provider.selectedCategoryId == null,
                          onTap: () {
                            _searchController.clear();
                            provider.clearFilters();
                          },
                        ),
                        const SizedBox(width: 8),
                        _ActivityFilterPill(
                          label: 'Pengeluaran',
                          isSelected: provider.selectedTypeFilter ==
                              TransactionType.expense,
                          onTap: () =>
                              provider.setTypeFilter(TransactionType.expense),
                        ),
                        const SizedBox(width: 8),
                        _ActivityFilterPill(
                          label: 'Pemasukan',
                          isSelected: provider.selectedTypeFilter ==
                              TransactionType.income,
                          onTap: () =>
                              provider.setTypeFilter(TransactionType.income),
                        ),
                        const SizedBox(width: 8),
                        ...activeCats.map((cat) {
                          final shortName = cat.name.split(' ').first;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: _ActivityFilterPill(
                              label: shortName,
                              isSelected: provider.selectedCategoryId == cat.id,
                              onTap: () => provider.setCategoryFilter(cat.id),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
            if (provider.isLoading)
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
                        color: AppColors.goldenYellowDeep,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        hasActiveFilters
                            ? 'Tidak ada transaksi cocok'
                            : 'Belum ada aktivitas bulan ini',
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
                                  Formatters.rupiah(group.expenseTotal),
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
          ],
        ),
      ),
    );
  }
}

class _ActivityFilterPill extends StatelessWidget {
  const _ActivityFilterPill({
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
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.charcoalDark
              : colorScheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color:
                isSelected ? AppColors.charcoalDark : colorScheme.outlineVariant,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: isSelected ? Colors.white : colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}
