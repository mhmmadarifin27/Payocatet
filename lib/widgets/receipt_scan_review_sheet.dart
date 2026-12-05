import 'package:material_ui/material_ui.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_theme_palette.dart';
import '../core/utils/formatters.dart';
import '../core/utils/receipt_parser.dart';
import '../models/category_model.dart';
import 'category_icon_badge.dart';

/// Keputusan pengguna setelah meninjau hasil scan nota.
class ReceiptScanReviewDecision {
  const ReceiptScanReviewDecision._({
    this.acceptedResult,
    this.retakeRequested = false,
  });

  const ReceiptScanReviewDecision.apply(ReceiptScanResult result)
      : this._(acceptedResult: result);

  const ReceiptScanReviewDecision.retake() : this._(retakeRequested: true);

  final ReceiptScanResult? acceptedResult;
  final bool retakeRequested;
}

Future<ReceiptScanReviewDecision?> showReceiptScanReviewSheet(
  BuildContext context, {
  required ReceiptScanResult result,
  required List<CategoryModel> activeExpenseCategories,
}) {
  return showModalBottomSheet<ReceiptScanReviewDecision>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (_) => ReceiptScanReviewSheet(
      result: result,
      activeExpenseCategories: activeExpenseCategories,
    ),
  );
}

class ReceiptScanReviewSheet extends StatefulWidget {
  const ReceiptScanReviewSheet({
    super.key,
    required this.result,
    required this.activeExpenseCategories,
  });

  final ReceiptScanResult result;
  final List<CategoryModel> activeExpenseCategories;

  @override
  State<ReceiptScanReviewSheet> createState() => _ReceiptScanReviewSheetState();
}

class _ReceiptScanReviewSheetState extends State<ReceiptScanReviewSheet> {
  int? _selectedAmount;
  bool _showRawText = false;

  @override
  void initState() {
    super.initState();
    _selectedAmount = widget.result.totalAmount ??
        (widget.result.amountCandidates.isNotEmpty
            ? widget.result.amountCandidates.first
            : null);
  }

  CategoryModel? get _suggestedCategory {
    final id = widget.result.suggestedCategoryId;
    if (id == null) return null;
    for (final cat in widget.activeExpenseCategories) {
      if (cat.id == id) return cat;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;
    final accent = context.accent;
    final result = widget.result;
    final category = _suggestedCategory;

    final (badgeLabel, badgeBg, badgeFg, badgeIcon) = switch (result.confidence) {
      ReceiptScanConfidence.high => (
          result.mathVerified ? 'Terverifikasi' : 'Akurat',
          AppColors.income.withValues(alpha: isDark ? 0.22 : 0.14),
          AppColors.income,
          Icons.verified_rounded,
        ),
      ReceiptScanConfidence.medium => (
          'Cek Sekilas',
          isDark ? accent.primary.withValues(alpha: 0.2) : accent.soft,
          accent.adaptiveLabel(isDark),
          Icons.auto_awesome_rounded,
        ),
      ReceiptScanConfidence.low => (
          'Perlu Cek',
          AppColors.budgetWarning.withValues(alpha: isDark ? 0.22 : 0.16),
          isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309),
          Icons.info_outline_rounded,
        ),
    };

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
              // Header: Ikon + Judul + Badge Confidence
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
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
                          'Hasil Scan Nota',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          'Periksa cepat sebelum dimasukkan ke form',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(badgeIcon, size: 13, color: badgeFg),
                        const SizedBox(width: 4),
                        Text(
                          badgeLabel,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: badgeFg,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Kartu Nominal Utama Terdeteksi
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark
                      ? accent.primary.withValues(alpha: 0.14)
                      : accent.soft.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: accent.primary.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Belanja Terdeteksi',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _selectedAmount != null && _selectedAmount! > 0
                          ? Formatters.rupiah(_selectedAmount!)
                          : 'Belum terbaca — isi manual di form',
                      key: const ValueKey('scan_review_amount'),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                        color: _selectedAmount != null && _selectedAmount! > 0
                            ? colorScheme.onSurface
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (result.mathVerified &&
                        _selectedAmount == result.totalAmount) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.calculate_outlined,
                            size: 14,
                            color: AppColors.income,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              'Cocok dengan perhitungan Tunai − Kembalian',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: AppColors.income,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),

              // Pilihan cepat 1-ketuk kandidat nominal lain di struk
              if (result.amountCandidates.length > 1) ...[
                const SizedBox(height: 12),
                Text(
                  'Bukan nominal ini? Pilih angka lain dari struk:',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: result.amountCandidates.map((amount) {
                    final selected = amount == _selectedAmount;
                    return InkWell(
                      key: ValueKey('scan_candidate_$amount'),
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => setState(() => _selectedAmount = amount),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? accent.activePillBg(isDark)
                              : colorScheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: selected
                                ? accent.activePillBg(isDark)
                                : colorScheme.outlineVariant,
                          ),
                        ),
                        child: Text(
                          Formatters.rupiah(amount),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight:
                                selected ? FontWeight.w800 : FontWeight.w600,
                            color: selected
                                ? accent.activePillFg(isDark)
                                : colorScheme.onSurface,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],

              const SizedBox(height: 14),

              // Rincian hasil deteksi lain (Toko, Tanggal, Metode, Kategori)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.55),
                  ),
                ),
                child: Column(
                  children: [
                    _ReviewRow(
                      icon: Icons.storefront_rounded,
                      label: 'Toko / Catatan',
                      value: result.merchantName ?? 'Tidak terdeteksi',
                      isMuted: result.merchantName == null,
                    ),
                    const Divider(height: 16),
                    _ReviewRow(
                      icon: Icons.calendar_today_rounded,
                      label: 'Tanggal',
                      value: result.date != null
                          ? Formatters.shortDatePaddedId(result.date!)
                          : 'Hari ini (otomatis)',
                      isMuted: result.date == null,
                    ),
                    const Divider(height: 16),
                    _ReviewRow(
                      icon: Icons.payments_outlined,
                      label: 'Metode Bayar',
                      value:
                          result.suggestedPaymentMethod ?? 'Tunai (default)',
                      isMuted: result.suggestedPaymentMethod == null,
                    ),
                    const Divider(height: 16),
                    Row(
                      children: [
                        Icon(
                          Icons.category_outlined,
                          size: 17,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Kategori',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        if (category != null) ...[
                          CategoryIconBadge(
                            iconKey: category.iconKey,
                            color: category.color,
                            size: 22,
                            showShadow: false,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            category.name,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ] else
                          Text(
                            'Pilih di form',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              // Bagian opsional lihat teks mentah hasil scan
              if (result.rawText.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                InkWell(
                  key: const ValueKey('scan_toggle_raw_text'),
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => setState(() => _showRawText = !_showRawText),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 6,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _showRawText
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          size: 18,
                          color: accent.adaptiveLabel(isDark),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _showRawText
                              ? 'Sembunyikan teks hasil scan'
                              : 'Lihat teks hasil scan',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: accent.adaptiveLabel(isDark),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_showRawText)
                  Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(maxHeight: 140),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color:
                            colorScheme.outlineVariant.withValues(alpha: 0.6),
                      ),
                    ),
                    child: SingleChildScrollView(
                      child: Text(
                        result.rawText,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontFamily: 'monospace',
                          fontSize: 11.5,
                          height: 1.35,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
              ],
                  ],
                ),
              ),
            ),

            // Tombol Aksi tersemat di bawah: Foto Ulang & Gunakan Hasil
            Container(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLowest,
                border: Border(
                  top: BorderSide(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.45),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton.icon(
                        key: const ValueKey('scan_retake_button'),
                        onPressed: () => Navigator.of(context).pop(
                          const ReceiptScanReviewDecision.retake(),
                        ),
                        style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text(
                          'Foto Ulang',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 48,
                      child: FilledButton.icon(
                        key: const ValueKey('scan_apply_button'),
                        onPressed: () {
                          final updated = result.copyWith(
                            totalAmount: _selectedAmount,
                          );
                          Navigator.of(context).pop(
                            ReceiptScanReviewDecision.apply(updated),
                          );
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: accent.activePillBg(isDark),
                          foregroundColor: accent.activePillFg(isDark),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.check_rounded, size: 19),
                        label: const Text(
                          'Gunakan Hasil',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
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
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isMuted = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool isMuted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Row(
      children: [
        Icon(icon, size: 17, color: colorScheme.onSurfaceVariant),
        const SizedBox(width: 10),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: isMuted ? FontWeight.w600 : FontWeight.w800,
              color: isMuted
                  ? colorScheme.onSurfaceVariant
                  : colorScheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}
