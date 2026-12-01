import 'package:material_ui/material_ui.dart';

import '../core/constants/app_colors.dart';
import '../core/utils/formatters.dart';

class SummaryCashflowCard extends StatelessWidget {
  const SummaryCashflowCard({
    super.key,
    required this.totalIncome,
    required this.totalExpense,
    required this.todayExpense,
    required this.monthlyBudget,
    required this.onBudgetTap,
  });

  final int totalIncome;
  final int totalExpense;
  final int todayExpense;
  final int monthlyBudget;
  final VoidCallback onBudgetTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final netBalance = totalIncome - totalExpense;
    final hasBudget = monthlyBudget > 0;
    final rawRatio = hasBudget ? totalExpense / monthlyBudget : 0.0;
    final clampedRatio = rawRatio.clamp(0.0, 1.0);
    final percentInt = (rawRatio * 100).round();
    final progressColor = AppColors.budgetProgressColor(rawRatio);
    final remaining = monthlyBudget - totalExpense;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0A3D3A),
            Color(0xFF0F766E),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F766E).withValues(alpha: 0.28),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            right: -30,
            top: -36,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
          Positioned(
            left: -24,
            bottom: -44,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Arus Kas Bulan Ini',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Hari ini: ${Formatters.rupiah(todayExpense)}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  Formatters.rupiah(netBalance, showSign: true),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _FlowMetricTile(
                        label: 'Pemasukan',
                        amount: Formatters.rupiah(totalIncome),
                        icon: Icons.arrow_downward_rounded,
                        iconBg: const Color(0xFF10B981).withValues(alpha: 0.25),
                        iconColor: const Color(0xFF6EE7B7),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _FlowMetricTile(
                        label: 'Pengeluaran',
                        amount: Formatters.rupiah(totalExpense),
                        icon: Icons.arrow_upward_rounded,
                        iconBg: const Color(0xFFEF4444).withValues(alpha: 0.25),
                        iconColor: const Color(0xFFFCA5A5),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Material(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: onBudgetTap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.track_changes_rounded,
                                size: 16,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Budget Pengeluaran',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: Colors.white.withValues(alpha: 0.92),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                hasBudget ? '$percentInt%' : 'Atur Budget',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: hasBudget
                                      ? _contrastBadgeColor(rawRatio)
                                      : const Color(0xFFA7F3D0),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          if (hasBudget) ...[
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: clampedRatio,
                                minHeight: 7,
                                backgroundColor:
                                    Colors.white.withValues(alpha: 0.2),
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  progressColor,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  remaining >= 0
                                      ? 'Sisa ${Formatters.rupiah(remaining)}'
                                      : 'Melebihi ${Formatters.rupiah(remaining.abs())}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.85),
                                  ),
                                ),
                                Text(
                                  'Batas ${Formatters.rupiah(monthlyBudget)}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: Colors.white.withValues(alpha: 0.78),
                                  ),
                                ),
                              ],
                            ),
                          ] else ...[
                            const SizedBox(height: 4),
                            Text(
                              'Ketuk untuk menentukan batas pengeluaran bulanan kamu.',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: Colors.white.withValues(alpha: 0.78),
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
        ],
      ),
    );
  }

  Color _contrastBadgeColor(double ratio) {
    if (ratio >= 1.0) return const Color(0xFFFCA5A5);
    if (ratio >= 0.75) return const Color(0xFFFDE68A);
    return const Color(0xFF6EE7B7);
  }
}

class _FlowMetricTile extends StatelessWidget {
  const _FlowMetricTile({
    required this.label,
    required this.amount,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
  });

  final String label;
  final String amount;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: iconBg,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 16, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.78),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  amount,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
