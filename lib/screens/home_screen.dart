import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_theme_palette.dart';
import '../core/utils/formatters.dart';
import '../models/category_model.dart';
import '../models/savings_entry_model.dart';
import '../models/savings_goal_model.dart';
import '../models/transaction_model.dart';
import '../models/transaction_type.dart';
import '../providers/finance_provider.dart';
import '../providers/notification_provider.dart';
import '../widgets/category_icon_badge.dart';
import '../widgets/payocatet_brand.dart';
import '../widgets/transaction_form_sheet.dart';
import '../widgets/transaction_tile.dart';
import 'categories_screen.dart';
import 'notifications_inbox_screen.dart';
import 'recurring_screen.dart';
import 'savings_screen.dart';
import 'transaction_detail_screen.dart';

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
    final accent = context.accent;
    final provider = context.watch<FinanceProvider>();
    final unreadNotifications = context.select<NotificationProvider, int>(
      (n) => n.unreadCount,
    );

    final expenseCategories =
        provider.activeCategories(type: TransactionType.expense);
    // Lewati kategori "Lainnya" di kotak cepat Beranda agar tidak terkesan dobel dengan "Lihat Semua"
    final specificExpenseCategories = expenseCategories
        .where(
          (c) =>
              c.iconKey != 'more_horiz' &&
              c.name.trim().toLowerCase() != 'lainnya',
        )
        .toList(growable: false);
    final quickCategories =
        specificExpenseCategories.take(7).toList(growable: false);

    final todayKey = Formatters.dateOnly(DateTime.now());
    final todayTxs = provider.monthTransactions
        .where((t) => Formatters.dateOnly(t.date) == todayKey)
        .toList(growable: false);
    final isShowingToday = todayTxs.isNotEmpty;
    final previewSource =
        isShowingToday ? todayTxs : provider.monthTransactions;
    const maxPreviewItems = 3;
    final previewTxs =
        previewSource.take(maxPreviewItems).toList(growable: false);
    final moreTransactionsCount =
        provider.monthTransactions.length - previewTxs.length;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: RefreshIndicator(
        color: AppColors.charcoalDark,
        backgroundColor: Colors.white,
        edgeOffset: MediaQuery.viewPaddingOf(context).top,
        onRefresh: () => _handleRefresh(provider),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            // Header Kuning Emas + Grid 8 Kategori Mengambang
            SliverToBoxAdapter(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    top: -1000,
                    left: 0,
                    right: 0,
                    height: 1248,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: accent.primary,
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(28),
                        ),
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
                          // Baris atas: Logo + Saldo (Pemasukan - Pengeluaran) + Eye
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
                                          color: accent.onPrimaryMuted,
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
                                              style: TextStyle(
                                                fontSize: 20,
                                                fontWeight: FontWeight.w900,
                                                height: 1.15,
                                                color: accent.onPrimary,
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
                                            color: accent.onPrimaryMuted,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Tooltip(
                                message: 'Notifikasi',
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Material(
                                      color: accent.headerActionBg,
                                      shape: CircleBorder(
                                        side: BorderSide(
                                          color: accent.headerActionBorder,
                                          width: 1.3,
                                        ),
                                      ),
                                      child: InkWell(
                                        key: const ValueKey(
                                          'home_notification_button',
                                        ),
                                        customBorder: const CircleBorder(),
                                        onTap: () => Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                NotificationsInboxScreen(
                                              onOpenActivity:
                                                  widget.onOpenActivity,
                                            ),
                                          ),
                                        ),
                                        child: SizedBox(
                                          width: 40,
                                          height: 40,
                                          child: Icon(
                                            unreadNotifications > 0
                                                ? Icons
                                                    .notifications_active_rounded
                                                : Icons
                                                    .notifications_none_rounded,
                                            size: 21,
                                            color: accent.onPrimary,
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (unreadNotifications > 0)
                                      Positioned(
                                        top: -3,
                                        right: -3,
                                        child: IgnorePointer(
                                          child: Container(
                                            constraints: const BoxConstraints(
                                              minWidth: 18,
                                              minHeight: 18,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.expense,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              border: Border.all(
                                                color: Colors.white,
                                                width: 1.6,
                                              ),
                                            ),
                                            alignment: Alignment.center,
                                            child: Text(
                                              unreadNotifications > 9
                                                  ? '9+'
                                                  : '$unreadNotifications',
                                              style: const TextStyle(
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w900,
                                                color: Colors.white,
                                                height: 1.0,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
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
                          // 4 Aksi Cepat: Catat, Rutin, Kategori, Tabungan (sejajar 4 kolom dengan kartu di bawahnya)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: _QuickActionButton(
                                    icon: Icons.add_box_outlined,
                                    label: 'Catat',
                                    onTap: () =>
                                        showTransactionFormSheet(context),
                                  ),
                                ),
                                Expanded(
                                  child: _QuickActionButton(
                                    icon: Icons.autorenew_rounded,
                                    label: 'Rutin',
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => const RecurringScreen(),
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: _QuickActionButton(
                                    icon: Icons.grid_view_rounded,
                                    label: 'Kategori',
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            const CategoriesScreen(),
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: _QuickActionButton(
                                    icon: Icons.savings_outlined,
                                    label: 'Tabungan',
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => const SavingsScreen(),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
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
                        Expanded(
                          child: Text(
                            isShowingToday
                                ? 'Transaksi Hari Ini'
                                : 'Transaksi Terbaru',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        DarkMonthPill(
                          selectedMonth: provider.selectedMonth,
                          onPrevious: () => provider.changeMonth(-1),
                          onNext: () => provider.changeMonth(1),
                          outlinedInDark: true,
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
                              color: accent.adaptiveAccent(isDark),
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
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => TransactionDetailScreen(
                                      transactionId: previewTxs[i].id,
                                      initialTransaction: previewTxs[i],
                                    ),
                                  ),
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
                            if (moreTransactionsCount > 0) ...[
                              Divider(
                                height: 1,
                                color: colorScheme.outlineVariant
                                    .withValues(alpha: 0.55),
                              ),
                              InkWell(
                                onTap: widget.onOpenActivity,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                        Text(
                                          'Lihat +$moreTransactionsCount transaksi lainnya',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w800,
                                            color: accent.adaptiveLabel(isDark),
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Icon(
                                          Icons.chevron_right_rounded,
                                          size: 18,
                                          color: accent.adaptiveLabel(isDark),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),
                    // Kartu Ringkasan Tabungan Saya (Celengan Target) berlatar Kuning Emas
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
    final accent = context.accent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: accent.headerChipBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: accent.onPrimary),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: accent.onPrimary,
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
    final accent = context.accent;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: accent.headerActionBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: accent.headerActionBorder,
                  width: 1.4,
                ),
              ),
              child: Icon(icon, size: 22, color: accent.onPrimary),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: accent.onPrimary,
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
    final accent = context.accent;
    final featuredGoal = goals.isEmpty
        ? null
        : goals.firstWhere(
            (g) => !g.isCompleted,
            orElse: () => goals.first,
          );

    return Container(
      decoration: BoxDecoration(
        color: accent.primary,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: accent.primary.withValues(alpha: isDark ? 0.24 : 0.34),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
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
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: accent.onPrimary,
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
                            style: TextStyle(
                              fontSize: 12.5,
                              color: accent.onPrimary
                                  .withValues(alpha: goals.isEmpty ? 0.8 : 0.92),
                              fontWeight: goals.isEmpty
                                  ? FontWeight.w600
                                  : FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkSurface : Colors.white,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        goals.isEmpty ? 'Mulai' : 'Kelola',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: isDark ? accent.darkAccent : accent.deep,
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
                      color: isDark
                          ? AppColors.darkSurface.withValues(alpha: 0.92)
                          : Colors.white.withValues(alpha: 0.94),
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
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: isDark
                                      ? Colors.white
                                      : AppColors.charcoalDark,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${featuredGoal.progressPercent}%',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: featuredGoal.isCompleted
                                    ? AppColors.income
                                    : accent.adaptiveLabel(isDark),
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
                                  color: accent.activePillBg(isDark),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '+ Setor',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    color: accent.activePillFg(isDark),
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
                            backgroundColor: isDark
                                ? Colors.white.withValues(alpha: 0.14)
                                : accent.soft,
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
      ),
    );
  }
}
