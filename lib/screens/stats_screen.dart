import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_theme_palette.dart';
import '../core/utils/formatters.dart';
import '../models/transaction_type.dart';
import '../providers/finance_provider.dart';
import '../widgets/category_icon_badge.dart';
import '../widgets/payocatet_brand.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  TransactionType _selectedType = TransactionType.expense;
  int _touchedIndex = -1;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;
    final accent = context.accent;
    final provider = context.watch<FinanceProvider>();
    final breakdown = provider.categoryBreakdown(_selectedType);
    final selectedTotal = _selectedType == TransactionType.expense
        ? provider.totalExpenseMonth
        : provider.totalIncomeMonth;
    final avgDaily = provider.averageDailyAmount(_selectedType).round();
    final touchedEntry = (_touchedIndex >= 0 && _touchedIndex < breakdown.length)
        ? breakdown[_touchedIndex]
        : null;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: RefreshIndicator(
        color: AppColors.charcoalDark,
        backgroundColor: Colors.white,
        edgeOffset: MediaQuery.viewPaddingOf(context).top,
        onRefresh: () => provider.refresh(),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 36),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header Kuning Emas + Pil Bulan Gelap + 2 Kartu Ringkasan (Total Bulan Ini & Rata-rata/Hari)
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          top: -1000,
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: accent.primary,
                              borderRadius: const BorderRadius.vertical(
                                bottom: Radius.circular(24),
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                          child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Text(
                        'Statistik',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: accent.onPrimary,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const Spacer(),
                      DarkMonthPill(
                        selectedMonth: provider.selectedMonth,
                        onColoredHeader: true,
                        onPrevious: () {
                          setState(() => _touchedIndex = -1);
                          provider.changeMonth(-1);
                        },
                        onNext: () {
                          setState(() => _touchedIndex = -1);
                          provider.changeMonth(1);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _StatsSummaryTile(
                          label: 'Total Bulan Ini',
                          value: Formatters.rupiah(selectedTotal),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StatsSummaryTile(
                          label: 'Rata-rata / Hari',
                          value: Formatters.rupiah(avgDaily),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
                      ],
                    ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Toggle Pengeluaran / Pemasukan
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: colorScheme.outlineVariant),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _StatsTypeTab(
                          label: 'Pengeluaran',
                          isSelected: _selectedType == TransactionType.expense,
                          onTap: () => setState(() {
                            _selectedType = TransactionType.expense;
                            _touchedIndex = -1;
                          }),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: _StatsTypeTab(
                          label: 'Pemasukan',
                          isSelected: _selectedType == TransactionType.income,
                          onTap: () => setState(() {
                            _selectedType = TransactionType.income;
                            _touchedIndex = -1;
                          }),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (breakdown.isEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 42,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: colorScheme.outlineVariant),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.donut_large_rounded,
                          size: 54,
                          color: accent.adaptiveAccent(isDark),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Belum ada data ${_selectedType.label.toLowerCase()}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Catat transaksi di bulan ${Formatters.monthYearId(provider.selectedMonth)} untuk melihat grafik kategori.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  // Grafik Donat Proporsi Kategori
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 20,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: colorScheme.outlineVariant),
                    ),
                    child: SizedBox(
                      height: 210,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          PieChart(
                            PieChartData(
                              centerSpaceRadius: 62,
                              sectionsSpace: 3,
                              pieTouchData: PieTouchData(
                                touchCallback: (event, response) {
                                  if (!event.isInterestedForInteractions ||
                                      response == null ||
                                      response.touchedSection == null) {
                                    if (_touchedIndex != -1) {
                                      setState(() => _touchedIndex = -1);
                                    }
                                    return;
                                  }
                                  final idx = response
                                      .touchedSection!.touchedSectionIndex;
                                  if (_touchedIndex != idx) {
                                    setState(() => _touchedIndex = idx);
                                  }
                                },
                              ),
                              sections: List.generate(breakdown.length, (i) {
                                final item = breakdown[i];
                                final isTouched = i == _touchedIndex;
                                return PieChartSectionData(
                                  color: item.category.color,
                                  value: item.amount.toDouble(),
                                  radius: isTouched ? 38 : 30,
                                  showTitle: false,
                                );
                              }),
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                touchedEntry != null
                                    ? touchedEntry.category.name
                                    : 'Total',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                Formatters.compactRupiah(
                                  touchedEntry?.amount ?? selectedTotal,
                                ),
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              if (touchedEntry != null)
                                Text(
                                  '${touchedEntry.percentage.round()}%',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: touchedEntry.category.color,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Rincian Kategori',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...breakdown.map((item) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: colorScheme.outlineVariant
                                .withValues(alpha: 0.7),
                          ),
                        ),
                        child: Row(
                          children: [
                            CategoryIconBadge(
                              iconKey: item.category.iconKey,
                              color: item.category.color,
                              size: 42,
                              showShadow: false,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          item.category.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '${Formatters.rupiah(item.amount)} (${item.percentage.round()}%)',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 7),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(999),
                                    child: LinearProgressIndicator(
                                      value: item.percentage / 100,
                                      minHeight: 6,
                                      backgroundColor:
                                          colorScheme.surfaceContainerHighest,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        item.category.color,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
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

class _StatsSummaryTile extends StatelessWidget {
  const _StatsSummaryTile({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isDark
                  ? Colors.white.withValues(alpha: 0.7)
                  : AppColors.mutedText,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w900,
              color: isDark ? Colors.white : AppColors.charcoalDark,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsTypeTab extends StatelessWidget {
  const _StatsTypeTab({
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
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: isSelected ? accent.activePillBg(isDark) : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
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
