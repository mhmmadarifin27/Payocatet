import 'package:material_ui/material_ui.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_theme_palette.dart';
import '../core/utils/formatters.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import 'category_icon_badge.dart';

class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.transaction,
    required this.category,
    required this.onTap,
    required this.onDismissed,
    this.hideAmount = false,
  });

  final TransactionModel transaction;
  final CategoryModel? category;
  final VoidCallback onTap;
  final VoidCallback onDismissed;
  final bool hideAmount;

  (IconData, String, Color) _paymentBadgeMeta(
    String method,
    AppAccentTheme accent,
    bool isDark,
  ) {
    final lower = method.toLowerCase();
    if (lower.contains('qris') || lower.contains('e-wallet')) {
      return (
        Icons.qr_code_2_rounded,
        'QRIS',
        isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7),
      );
    }
    if (lower.contains('transfer')) {
      return (
        Icons.account_balance_outlined,
        'Transfer',
        isDark ? const Color(0xFFA78BFA) : const Color(0xFF6D28D9),
      );
    }
    return (
      Icons.payments_outlined,
      'Tunai',
      accent.adaptiveAccent(isDark),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;
    final themeAccent = context.accent;
    final categoryAccent = category?.color ?? const Color(0xFF64748B);
    final iconKey = category?.iconKey ?? 'more_horiz';
    final categoryName = category?.name ?? 'Tanpa Kategori';
    final displayTitle =
        transaction.note.trim().isNotEmpty ? transaction.note : categoryName;
    final isIncome = transaction.isIncome;
    final amountColor = isIncome ? AppColors.income : colorScheme.onSurface;
    final signedAmount = hideAmount
        ? 'Rp •••••'
        : (isIncome
            ? '+${Formatters.rupiah(transaction.amount)}'
            : '-${Formatters.rupiah(transaction.amount)}');
    final timestampText = Formatters.transactionTimestampId(
      transaction.date,
      transaction.createdAt,
    );
    final (payIcon, payLabel, payColor) = _paymentBadgeMeta(
      transaction.paymentMethod,
      themeAccent,
      isDark,
    );

    return Dismissible(
      key: ValueKey('tx_${transaction.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: colorScheme.errorContainer,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.delete_outline_rounded,
              color: colorScheme.onErrorContainer,
            ),
            const SizedBox(width: 6),
            Text(
              'Hapus',
              style: theme.textTheme.labelLarge?.copyWith(
                color: colorScheme.onErrorContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
      onDismissed: (_) => onDismissed(),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              CategoryIconBadge(
                iconKey: iconKey,
                color: categoryAccent,
                size: 44,
                isCircular: false,
                showShadow: false,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            timestampText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        if (transaction.isFromRecurring) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: themeAccent.primary,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Rutin',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: themeAccent.onPrimary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    signedAmount,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: amountColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2.5,
                    ),
                    decoration: BoxDecoration(
                      color: payColor.withValues(alpha: isDark ? 0.20 : 0.12),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(payIcon, size: 11.5, color: payColor),
                        const SizedBox(width: 3.5),
                        Text(
                          payLabel,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: payColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
