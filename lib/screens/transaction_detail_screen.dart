import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_theme_palette.dart';
import '../core/utils/formatters.dart';
import '../models/transaction_model.dart';
import '../providers/finance_provider.dart';
import '../widgets/category_icon_badge.dart';
import '../widgets/transaction_form_sheet.dart';

/// Halaman Detail Transaksi bergaya struk modern dengan tombol Edit & Hapus.
class TransactionDetailScreen extends StatefulWidget {
  const TransactionDetailScreen({
    super.key,
    required this.transactionId,
    required this.initialTransaction,
  });

  final String transactionId;
  final TransactionModel initialTransaction;

  @override
  State<TransactionDetailScreen> createState() =>
      _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends State<TransactionDetailScreen> {
  bool _isDeleting = false;

  TransactionModel? _resolveCurrent(FinanceProvider provider) {
    for (final tx in provider.monthTransactions) {
      if (tx.id == widget.transactionId) return tx;
    }
    for (final tx in provider.filteredTransactions) {
      if (tx.id == widget.transactionId) return tx;
    }
    return widget.initialTransaction;
  }

  Future<void> _handleEdit(TransactionModel tx) async {
    await showTransactionFormSheet(
      context,
      initialTransaction: tx,
    );
  }

  Future<void> _handleDelete(
    FinanceProvider provider,
    TransactionModel tx,
  ) async {
    if (_isDeleting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Transaksi?'),
        content: Text(
          'Hapus ${tx.type.label.toLowerCase()} ${Formatters.rupiah(tx.amount)} ini dari riwayat?',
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

    if (confirmed != true || !mounted) return;
    setState(() => _isDeleting = true);
    try {
      await provider.deleteTransaction(tx.id);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop(true);
      messenger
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
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  IconData _paymentIcon(String method) {
    final lower = method.toLowerCase();
    if (lower.contains('qris') || lower.contains('e-wallet')) {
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
    final accent = context.accent;
    final provider = context.watch<FinanceProvider>();
    final tx = _resolveCurrent(provider) ?? widget.initialTransaction;
    final category = provider.categoryById(tx.categoryId);

    final categoryName = category?.name ?? 'Tanpa Kategori';
    final categoryColor = category?.color ?? const Color(0xFF64748B);
    final iconKey = category?.iconKey ?? 'more_horiz';
    final isIncome = tx.isIncome;
    final signedAmount = isIncome
        ? '+${Formatters.rupiah(tx.amount)}'
        : '-${Formatters.rupiah(tx.amount)}';
    final amountColor = isIncome ? AppColors.income : colorScheme.onSurface;
    final displayTitle = tx.note.trim().isNotEmpty ? tx.note.trim() : categoryName;
    final shortRef = tx.id.length >= 8
        ? '#${tx.id.substring(0, 8).toUpperCase()}'
        : '#${tx.id.toUpperCase()}';

    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: const Text('Detail Transaksi'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
        children: [
          // Kartu Struk Utama
          Container(
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: colorScheme.outlineVariant.withValues(alpha: 0.7),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.24 : 0.05),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Bagian Atas Struk: Ikon Kategori + Judul + Nominal Besar
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                  decoration: BoxDecoration(
                    color: isDark
                        ? accent.primary.withValues(alpha: 0.12)
                        : accent.soft.withValues(alpha: 0.65),
                  ),
                  child: Column(
                    children: [
                      CategoryIconBadge(
                        iconKey: iconKey,
                        color: categoryColor,
                        size: 64,
                        isCircular: false,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        displayTitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        signedAmount,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: amountColor,
                          letterSpacing: -0.6,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        alignment: WrapAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isIncome
                                  ? AppColors.income.withValues(alpha: 0.16)
                                  : colorScheme.surfaceContainerLowest,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: isIncome
                                    ? AppColors.income.withValues(alpha: 0.45)
                                    : colorScheme.outlineVariant,
                              ),
                            ),
                            child: Text(
                              tx.type.label,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: isIncome
                                    ? AppColors.income
                                    : colorScheme.onSurface,
                              ),
                            ),
                          ),
                          if (tx.isFromRecurring)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: accent.primary,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'Transaksi Rutin',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: accent.onPrimary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Rincian Detail Transaksi
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Rincian Transaksi',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _DetailInfoRow(
                        icon: Icons.schedule_rounded,
                        label: 'Tanggal & Waktu',
                        value: Formatters.fullDateTimeId(tx.date, tx.createdAt),
                      ),
                      _detailDivider(colorScheme),
                      _DetailInfoRow(
                        icon: Icons.category_outlined,
                        label: 'Kategori',
                        value: categoryName,
                        valueDotColor: categoryColor,
                      ),
                      _detailDivider(colorScheme),
                      _DetailInfoRow(
                        icon: _paymentIcon(tx.paymentMethod),
                        label: 'Metode Pembayaran',
                        value: tx.paymentMethod,
                      ),
                      _detailDivider(colorScheme),
                      _DetailInfoRow(
                        icon: Icons.notes_rounded,
                        label: 'Catatan',
                        value: tx.note.trim().isNotEmpty
                            ? tx.note.trim()
                            : 'Tidak ada catatan',
                        mutedValue: tx.note.trim().isEmpty,
                      ),
                      _detailDivider(colorScheme),
                      _DetailInfoRow(
                        icon: Icons.autorenew_rounded,
                        label: 'Sumber',
                        value: tx.isFromRecurring
                            ? 'Otomatis (Jadwal Rutin)'
                            : 'Input Manual',
                      ),
                      _detailDivider(colorScheme),
                      _DetailInfoRow(
                        icon: Icons.tag_rounded,
                        label: 'ID Referensi',
                        value: shortRef,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerLowest,
            border: Border(
              top: BorderSide(
                color: colorScheme.outlineVariant.withValues(alpha: 0.65),
              ),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 50,
                  child: OutlinedButton.icon(
                    key: const ValueKey('detail_delete_button'),
                    onPressed:
                        _isDeleting ? null : () => _handleDelete(provider, tx),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colorScheme.error,
                      side: BorderSide(
                        color: colorScheme.error.withValues(alpha: 0.55),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    icon: const Icon(Icons.delete_outline_rounded, size: 20),
                    label: const Text(
                      'Hapus',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 50,
                  child: FilledButton.icon(
                    key: const ValueKey('detail_edit_button'),
                    onPressed: _isDeleting ? null : () => _handleEdit(tx),
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    label: const Text('Edit Transaksi'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailDivider(ColorScheme colorScheme) {
    return Divider(
      height: 22,
      color: colorScheme.outlineVariant.withValues(alpha: 0.5),
    );
  }
}

class _DetailInfoRow extends StatelessWidget {
  const _DetailInfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueDotColor,
    this.mutedValue = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueDotColor;
  final bool mutedValue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: colorScheme.onSurfaceVariant),
        const SizedBox(width: 10),
        Expanded(
          flex: 5,
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 6,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (valueDotColor != null) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: valueDotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  value,
                  textAlign: TextAlign.right,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: mutedValue ? FontWeight.w500 : FontWeight.w700,
                    color: mutedValue
                        ? colorScheme.onSurfaceVariant
                        : colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
