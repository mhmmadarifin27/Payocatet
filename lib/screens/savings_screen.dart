import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_theme_palette.dart';
import '../core/constants/payment_methods.dart';
import '../core/utils/formatters.dart';
import '../models/savings_entry_model.dart';
import '../models/savings_goal_model.dart';
import '../providers/finance_provider.dart';
import '../widgets/category_icon_badge.dart';
import '../widgets/keyboard_inset_padding.dart';
import 'splash_screen.dart';

class SavingsScreen extends StatelessWidget {
  const SavingsScreen({super.key});

  Future<void> _openGoalForm(
    BuildContext context, {
    SavingsGoalModel? existing,
  }) async {
    await showSavingsGoalFormSheet(context, existing: existing);
  }

  Future<void> _openEntrySheet(
    BuildContext context, {
    required SavingsGoalModel goal,
    SavingsEntryType initialType = SavingsEntryType.deposit,
  }) async {
    await showSavingsEntrySheet(
      context,
      goal: goal,
      initialType: initialType,
    );
  }

  Future<void> _openDetailSheet(
    BuildContext context, {
    required SavingsGoalModel goal,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) => _SavingsDetailSheet(goalId: goal.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;
    final accent = context.accent;
    final provider = context.watch<FinanceProvider>();

    final activeGoals = provider.activeSavingsGoals;
    final completedGoals = provider.completedSavingsGoals;
    final totalSaved = provider.totalSavingsAmount;
    final totalTarget = provider.totalSavingsTarget;
    final overallRatio =
        totalTarget > 0 ? (totalSaved / totalTarget).clamp(0.0, 1.0) : 0.0;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: const Text('Tabungan'),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () => _openGoalForm(context),
              child: Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: AppColors.charcoalDark,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.add_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.charcoalDark,
        backgroundColor: Colors.white,
        onRefresh: () => provider.refresh(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
          children: [
            // Kartu Ringkasan Total Tabungan (mengikuti warna tema di Mode Terang, gelap di Mode Gelap)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: isDark
                    ? null
                    : LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [accent.primary, accent.deep],
                      ),
                color: isDark ? AppColors.charcoalCard : null,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: (isDark ? Colors.black : accent.primary)
                        .withValues(alpha: isDark ? 0.35 : 0.28),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? accent.darkAccent.withValues(alpha: 0.18)
                              : Colors.white.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.savings_rounded,
                              size: 14,
                              color: isDark ? accent.darkAccent : Colors.white,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'Celengan PayoCatet',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color:
                                    isDark ? accent.darkAccent : Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      if (totalTarget > 0)
                        Text(
                          '${(overallRatio * 100).round()}%',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: isDark ? accent.darkAccent : Colors.white,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Total Tabungan Terkumpul',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Colors.white.withValues(alpha: 0.85),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    Formatters.rupiah(totalSaved),
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: -0.6,
                    ),
                  ),
                  if (totalTarget > 0) ...[
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: overallRatio,
                        minHeight: 8,
                        backgroundColor: Colors.white.withValues(alpha: 0.24),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          isDark ? accent.darkAccent : Colors.white,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _SummaryBadge(
                        icon: Icons.flag_rounded,
                        label: '${activeGoals.length} Target Aktif',
                      ),
                      _SummaryBadge(
                        icon: Icons.check_circle_rounded,
                        label: '${completedGoals.length} Tercapai',
                        iconColor: AppColors.income,
                      ),
                      if (totalTarget > 0)
                        _SummaryBadge(
                          icon: Icons.track_changes_rounded,
                          label:
                              'Target ${Formatters.compactRupiah(totalTarget)}',
                        ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            if (provider.savingsGoals.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 28,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.75),
                  ),
                ),
                child: Column(
                  children: [
                    SizedBox(
                      width: 112,
                      height: 112,
                      child: Image.asset(
                        SplashScreen.waveMascotAsset,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const CategoryIconBadge(
                          iconKey: 'savings',
                          color: AppColors.income,
                          size: 72,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Belum ada target tabungan',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Sisihkan sisa uang harian sedikit demi sedikit untuk dana darurat atau barang impianmu.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      onPressed: () => _openGoalForm(context),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Buat Target Pertama'),
                    ),
                  ],
                ),
              )
            else ...[
              if (activeGoals.isNotEmpty) ...[
                Text(
                  'Target Aktif (${activeGoals.length})',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                ...activeGoals.map(
                  (goal) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _SavingsGoalCard(
                      goal: goal,
                      onTapDetail: () => _openDetailSheet(context, goal: goal),
                      onDeposit: () => _openEntrySheet(
                        context,
                        goal: goal,
                        initialType: SavingsEntryType.deposit,
                      ),
                      onWithdraw: () => _openEntrySheet(
                        context,
                        goal: goal,
                        initialType: SavingsEntryType.withdraw,
                      ),
                    ),
                  ),
                ),
              ],
              if (completedGoals.isNotEmpty) ...[
                if (activeGoals.isNotEmpty) const SizedBox(height: 10),
                Text(
                  'Target Tercapai (${completedGoals.length})',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.income,
                  ),
                ),
                const SizedBox(height: 10),
                ...completedGoals.map(
                  (goal) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _SavingsGoalCard(
                      goal: goal,
                      onTapDetail: () => _openDetailSheet(context, goal: goal),
                      onDeposit: () => _openEntrySheet(
                        context,
                        goal: goal,
                        initialType: SavingsEntryType.deposit,
                      ),
                      onWithdraw: () => _openEntrySheet(
                        context,
                        goal: goal,
                        initialType: SavingsEntryType.withdraw,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _SummaryBadge extends StatelessWidget {
  const _SummaryBadge({
    required this.icon,
    required this.label,
    this.iconColor,
  });

  final IconData icon;
  final String label;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveColor =
        iconColor ?? (isDark ? context.accent.darkAccent : Colors.white);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: isDark ? 0.10 : 0.18),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: effectiveColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _SavingsGoalCard extends StatelessWidget {
  const _SavingsGoalCard({
    required this.goal,
    required this.onTapDetail,
    required this.onDeposit,
    required this.onWithdraw,
  });

  final SavingsGoalModel goal;
  final VoidCallback onTapDetail;
  final VoidCallback onDeposit;
  final VoidCallback onWithdraw;

  String? _buildHintText() {
    if (goal.isCompleted) {
      return 'Target tercapai 100%! Keren!';
    }
    final daily = goal.recommendedDailyDeposit();
    final days = goal.daysRemaining();
    if (daily != null && days != null) {
      if (days < 0) {
        return 'Lewat deadline • Kurang ${Formatters.rupiah(goal.remainingAmount)}';
      }
      if (days == 0) {
        return 'Hari terakhir • Kurang ${Formatters.rupiah(goal.remainingAmount)}';
      }
      return 'Sisihkan ${Formatters.compactRupiah(daily)}/hari • $days hari lagi';
    }
    return 'Kurang ${Formatters.rupiah(goal.remainingAmount)} lagi';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;
    final barColor = goal.isCompleted ? AppColors.income : goal.color;
    final hintText = _buildHintText();

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: goal.isCompleted
              ? AppColors.income.withValues(alpha: 0.45)
              : colorScheme.outlineVariant.withValues(alpha: 0.72),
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
        onTap: onTapDetail,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CategoryIconBadge(
                    iconKey: goal.iconKey,
                    color: goal.color,
                    size: 48,
                    isCircular: false,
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
                                goal.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: barColor.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                goal.isCompleted
                                    ? 'Tercapai'
                                    : '${goal.progressPercent}%',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: barColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (hintText != null) ...[
                          const SizedBox(height: 3),
                          Text(
                            hintText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: goal.isCompleted
                                  ? AppColors.income
                                  : colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Text(
                    Formatters.rupiah(goal.currentAmount),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '/ ${Formatters.rupiah(goal.targetAmount)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: goal.progressRatio,
                  minHeight: 8,
                  backgroundColor: colorScheme.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(barColor),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: onDeposit,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(40),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Setor'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: goal.currentAmount > 0 ? onWithdraw : null,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(40),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      icon: const Icon(Icons.south_west_rounded, size: 16),
                      label: const Text(
                        'Tarik',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Riwayat & Detail',
                    onPressed: onTapDetail,
                    icon: const Icon(Icons.history_rounded, size: 20),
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

/// Membuka *bottom sheet* tambah atau edit Target Tabungan.
Future<void> showSavingsGoalFormSheet(
  BuildContext context, {
  SavingsGoalModel? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (_) => KeyboardInsetPadding(
      child: _SavingsGoalFormSheet(existing: existing),
    ),
  );
}

class _SavingsGoalFormSheet extends StatefulWidget {
  const _SavingsGoalFormSheet({this.existing});

  final SavingsGoalModel? existing;

  @override
  State<_SavingsGoalFormSheet> createState() => _SavingsGoalFormSheetState();
}

class _SavingsGoalFormSheetState extends State<_SavingsGoalFormSheet> {
  static const List<String> _goalIconKeys = [
    'savings',
    'emoji:🎯',
    'emoji:💰',
    'emoji:📱',
    'emoji:💻',
    'emoji:🛵',
    'emoji:🚗',
    'emoji:✈️',
    'emoji:🏠',
    'emoji:🎓',
    'emoji:👟',
    'emoji:📷',
    'emoji:💍',
    'emoji:🏖️',
    'emoji:🎁',
    'emoji:⭐',
    'payments',
    'card_giftcard',
    'shopping_bag',
    'medical_services',
  ];

  static const List<int> _quickTargets = [
    100000,
    500000,
    1000000,
    5000000,
  ];

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _targetController = TextEditingController();

  String _iconKey = 'savings';
  String _colorHex = '#10B981';
  DateTime? _deadline;
  bool _isSaving = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _nameController.text = existing.name;
      _targetController.text = Formatters.formatNumber(existing.targetAmount);
      _iconKey = existing.iconKey;
      _colorHex = existing.colorHex;
      _deadline = existing.deadline;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _targetController.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final initial = _deadline ?? now.add(const Duration(days: 30));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(now) ? now : initial,
      firstDate: Formatters.stripTime(now),
      lastDate: DateTime(now.year + 10, 12, 31),
    );
    if (picked != null) {
      setState(() => _deadline = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;
    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    try {
      final provider = context.read<FinanceProvider>();
      final existing = widget.existing;
      final targetAmount = Formatters.parseAmount(_targetController.text);
      final goal = SavingsGoalModel(
        id: existing?.id ?? '',
        name: _nameController.text.trim(),
        targetAmount: targetAmount,
        currentAmount: existing?.currentAmount ?? 0,
        iconKey: _iconKey,
        colorHex: _colorHex,
        deadline: _deadline,
        isCompleted: (existing?.currentAmount ?? 0) >= targetAmount,
        createdAt: existing?.createdAt,
      );

      await provider.saveSavingsGoal(goal);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              existing != null
                  ? 'Target "${goal.name}" diperbarui'
                  : 'Target "${goal.name}" berhasil dibuat',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText = e.toString().replaceFirst('Bad state: ', '');
      });
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final previewColor = AppColors.fromHex(_colorHex);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(
                    widget.existing != null
                        ? 'Edit Target Tabungan'
                        : 'Buat Target Tabungan',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Center(
                child: CategoryIconBadge(
                  iconKey: _iconKey,
                  color: previewColor,
                  size: 62,
                  isCircular: false,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                maxLength: 40,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Nama Target',
                  hintText: 'Mis. Dana Darurat, Beli Sepatu',
                  prefixIcon: Icon(Icons.flag_outlined),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Nama target tidak boleh kosong';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _targetController,
                keyboardType: TextInputType.number,
                inputFormatters: [ThousandsSeparatorInputFormatter()],
                decoration: const InputDecoration(
                  labelText: 'Target Nominal',
                  prefixText: 'Rp ',
                  hintText: '500.000',
                  prefixIcon: Icon(Icons.savings_outlined),
                ),
                validator: (v) {
                  if (Formatters.parseAmount(v ?? '') <= 0) {
                    return 'Target nominal harus lebih dari Rp 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _quickTargets.map((amount) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        label: Text(
                          Formatters.compactRupiah(amount),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        onPressed: () => setState(() {
                          _targetController.text =
                              Formatters.formatNumber(amount);
                        }),
                        visualDensity: VisualDensity.compact,
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickDeadline,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.event_rounded, size: 18),
                      label: Text(
                        _deadline != null
                            ? 'Target: ${Formatters.shortDateId(_deadline!)}'
                            : 'Tambah Target Tanggal (Opsional)',
                      ),
                    ),
                  ),
                  if (_deadline != null) ...[
                    const SizedBox(width: 6),
                    IconButton(
                      tooltip: 'Hapus tanggal target',
                      onPressed: () => setState(() => _deadline = null),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Pilih Ikon',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 52,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _goalIconKeys.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final key = _goalIconKeys[index];
                    final selected = key == _iconKey;
                    return InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => setState(() => _iconKey = key),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.all(2.5),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: selected
                                ? context.accent.primary
                                : Colors.transparent,
                            width: 2.2,
                          ),
                        ),
                        child: CategoryIconBadge(
                          iconKey: key,
                          color: selected
                              ? previewColor
                              : colorScheme.onSurfaceVariant
                                  .withValues(alpha: 0.7),
                          size: 42,
                          isCircular: false,
                          muted: !selected,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Pilih Warna',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: AppColors.categoryPaletteHex.map((hex) {
                  final color = AppColors.fromHex(hex);
                  final selected =
                      hex.toUpperCase() == _colorHex.toUpperCase();
                  return GestureDetector(
                    onTap: () => setState(() => _colorHex = hex),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected
                              ? colorScheme.onSurface
                              : Colors.transparent,
                          width: 2.2,
                        ),
                      ),
                      child: selected
                          ? const Icon(
                              Icons.check_rounded,
                              color: Colors.white,
                              size: 16,
                            )
                          : null,
                    ),
                  );
                }).toList(),
              ),
              if (_errorText != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    _errorText!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onErrorContainer,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              SizedBox(
                height: 52,
                child: FilledButton(
                  onPressed: _isSaving ? null : _submit,
                  child: _isSaving
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: context.accent.onPrimary,
                          ),
                        )
                      : Text(
                          widget.existing != null
                              ? 'Simpan Perubahan'
                              : 'Simpan Target',
                        ),
                ),
              ),
            ],
          ),
        ),
    );
  }
}

/// Membuka *bottom sheet* setor / tarik tabungan cepat.
Future<void> showSavingsEntrySheet(
  BuildContext context, {
  required SavingsGoalModel goal,
  SavingsEntryType initialType = SavingsEntryType.deposit,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (_) => KeyboardInsetPadding(
      child: _SavingsEntrySheet(goal: goal, initialType: initialType),
    ),
  );
}

class _SavingsEntrySheet extends StatefulWidget {
  const _SavingsEntrySheet({
    required this.goal,
    required this.initialType,
  });

  final SavingsGoalModel goal;
  final SavingsEntryType initialType;

  @override
  State<_SavingsEntrySheet> createState() => _SavingsEntrySheetState();
}

class _SavingsEntrySheetState extends State<_SavingsEntrySheet> {
  static const List<int> _quickAmounts = [
    5000,
    10000,
    20000,
    50000,
    100000,
  ];

  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  late SavingsEntryType _type = widget.initialType;
  DateTime _selectedDate = DateTime.now();
  bool _syncWithCashflow = true;
  String _paymentMethod = PaymentMethods.all.first;
  bool _isSaving = false;
  String? _errorText;

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _addQuickAmount(int delta) {
    final current = Formatters.parseAmount(_amountController.text);
    final next = current + delta;
    _amountController.text = Formatters.formatNumber(next);
    _amountController.selection = TextSelection.collapsed(
      offset: _amountController.text.length,
    );
    setState(() => _errorText = null);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(now.year - 5, 1, 1),
      lastDate: DateTime(now.year + 1, 12, 31),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;
    final amount = Formatters.parseAmount(_amountController.text);
    if (_type == SavingsEntryType.withdraw &&
        amount > widget.goal.currentAmount) {
      setState(() {
        _errorText =
            'Nominal penarikan melebihi saldo celengan (${Formatters.rupiah(widget.goal.currentAmount)}).';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    try {
      final provider = context.read<FinanceProvider>();
      final wasCompleted = widget.goal.isCompleted;
      final updated = await provider.recordSavingsEntry(
        goal: widget.goal,
        type: _type,
        amount: amount,
        note: _noteController.text,
        date: _selectedDate,
        syncWithCashflow: _syncWithCashflow,
        paymentMethod: _paymentMethod,
      );

      if (!mounted) return;
      Navigator.of(context).pop();
      final reachedNow = !wasCompleted && updated.isCompleted;
      final message = reachedNow
          ? 'Selamat! Target "${updated.name}" tercapai 100%!'
          : (_type == SavingsEntryType.deposit
              ? 'Berhasil setor ${Formatters.rupiah(amount)} ke "${updated.name}"'
              : 'Berhasil tarik ${Formatters.rupiah(amount)} dari "${updated.name}"');

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(message),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText = e.toString().replaceFirst('Bad state: ', '');
      });
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;
    final isDeposit = _type == SavingsEntryType.deposit;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CategoryIconBadge(
                    iconKey: widget.goal.iconKey,
                    color: widget.goal.color,
                    size: 40,
                    isCircular: false,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.goal.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Terkumpul ${Formatters.rupiah(widget.goal.currentAmount)} / ${Formatters.rupiah(widget.goal.targetAmount)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Toggle Setor / Tarik
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _EntryTypePill(
                        label: 'Setor Tabungan',
                        isSelected: isDeposit,
                        onTap: () => setState(() {
                          _type = SavingsEntryType.deposit;
                          _errorText = null;
                        }),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: _EntryTypePill(
                        label: 'Tarik Dana',
                        isSelected: !isDeposit,
                        onTap: () => setState(() {
                          _type = SavingsEntryType.withdraw;
                          _errorText = null;
                        }),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              // Input Nominal Besar berwarna lembut sesuai tema
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: isDark
                      ? context.accent.primary.withValues(alpha: 0.16)
                      : context.accent.soft,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: context.accent.adaptiveSolid(isDark),
                    width: 1.6,
                  ),
                ),
                child: TextFormField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  inputFormatters: [ThousandsSeparatorInputFormatter()],
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: isDark ? Colors.white : AppColors.charcoalDark,
                    letterSpacing: -0.5,
                  ),
                  decoration: InputDecoration(
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                    labelText: 'Nominal',
                    floatingLabelBehavior: FloatingLabelBehavior.never,
                    prefixText: 'Rp ',
                    prefixStyle: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: context.accent.adaptiveLabel(isDark),
                    ),
                    hintText: '0',
                  ),
                  validator: (value) {
                    if (Formatters.parseAmount(value ?? '') <= 0) {
                      return 'Masukkan nominal lebih dari Rp 0';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ..._quickAmounts.map(
                      (nominal) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(
                          label: Text(
                            '+${nominal ~/ 1000}rb',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          onPressed: () => _addQuickAmount(nominal),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ),
                    if (!isDeposit && widget.goal.currentAmount > 0)
                      ActionChip(
                        label: const Text(
                          'Tarik Semua',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        onPressed: () => setState(() {
                          _amountController.text = Formatters.formatNumber(
                            widget.goal.currentAmount,
                          );
                          _errorText = null;
                        }),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _noteController,
                      maxLength: 60,
                      decoration: const InputDecoration(
                        labelText: 'Catatan (opsional)',
                        hintText: 'Sisa uang harian',
                        counterText: '',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: _pickDate,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.calendar_today_rounded, size: 16),
                    label: Text(
                      Formatters.shortDateId(_selectedDate).split(' ').take(2).join(' '),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Sakelar Hubungkan ke Arus Kas Utama
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.7),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Catat ke Arus Kas Utama',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            isDeposit
                                ? 'Saldo Beranda otomatis berkurang sesuai setoran'
                                : 'Saldo Beranda otomatis bertambah dari tarikan',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _syncWithCashflow,
                      onChanged: (v) => setState(() => _syncWithCashflow = v),
                    ),
                  ],
                ),
              ),
              if (_syncWithCashflow) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: PaymentMethods.all.map((method) {
                    final selected = method == _paymentMethod;
                    return ChoiceChip(
                      label: Text(method),
                      selected: selected,
                      onSelected: (_) =>
                          setState(() => _paymentMethod = method),
                    );
                  }).toList(),
                ),
              ],
              if (_errorText != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    _errorText!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onErrorContainer,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              SizedBox(
                height: 52,
                child: FilledButton(
                  onPressed: _isSaving ? null : _submit,
                  child: _isSaving
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: context.accent.onPrimary,
                          ),
                        )
                      : Text(
                          isDeposit ? 'Simpan Setoran' : 'Tarik Tabungan',
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
    );
  }
}

class _EntryTypePill extends StatelessWidget {
  const _EntryTypePill({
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

class _SavingsDetailSheet extends StatefulWidget {
  const _SavingsDetailSheet({required this.goalId});

  final String goalId;

  @override
  State<_SavingsDetailSheet> createState() => _SavingsDetailSheetState();
}

class _SavingsDetailSheetState extends State<_SavingsDetailSheet> {
  late Future<List<SavingsEntryModel>> _entriesFuture;

  @override
  void initState() {
    super.initState();
    _entriesFuture =
        context.read<FinanceProvider>().fetchSavingsEntries(widget.goalId);
  }

  void _reloadEntries() {
    setState(() {
      _entriesFuture =
          context.read<FinanceProvider>().fetchSavingsEntries(widget.goalId);
    });
  }

  Future<void> _confirmDelete(SavingsGoalModel goal) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Hapus "${goal.name}"?'),
        content: const Text(
          'Target tabungan dan riwayat setor/tariknya akan dihapus. Transaksi yang sudah tercatat di arus kas utama tidak ikut terhapus.',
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

    if (confirmed == true && mounted) {
      await context.read<FinanceProvider>().deleteSavingsGoal(goal.id);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Target "${goal.name}" dihapus'),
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
    final goal = provider.savingsGoals.cast<SavingsGoalModel?>().firstWhere(
          (g) => g?.id == widget.goalId,
          orElse: () => null,
        );

    if (goal == null) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: Text('Target tabungan tidak ditemukan')),
      );
    }

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.78,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CategoryIconBadge(
                  iconKey: goal.iconKey,
                  color: goal.color,
                  size: 46,
                  isCircular: false,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        goal.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${Formatters.rupiah(goal.currentAmount)} / ${Formatters.rupiah(goal.targetAmount)} (${goal.progressPercent}%)',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Edit target',
                  onPressed: () async {
                    await showSavingsGoalFormSheet(context, existing: goal);
                    if (mounted) _reloadEntries();
                  },
                  icon: const Icon(Icons.edit_outlined, size: 20),
                ),
                IconButton(
                  tooltip: 'Hapus target',
                  onPressed: () => _confirmDelete(goal),
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: colorScheme.error,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () async {
                      await showSavingsEntrySheet(
                        context,
                        goal: goal,
                        initialType: SavingsEntryType.deposit,
                      );
                      if (mounted) _reloadEntries();
                    },
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Setor'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: goal.currentAmount > 0
                        ? () async {
                            await showSavingsEntrySheet(
                              context,
                              goal: goal,
                              initialType: SavingsEntryType.withdraw,
                            );
                            if (mounted) _reloadEntries();
                          }
                        : null,
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    icon: const Icon(Icons.south_west_rounded, size: 16),
                    label: const Text('Tarik'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              'Riwayat Mutasi',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: FutureBuilder<List<SavingsEntryModel>>(
                future: _entriesFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  final entries = snapshot.data ?? const [];
                  if (entries.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        'Belum ada riwayat setoran atau penarikan pada target ini.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    );
                  }
                  return ListView.separated(
                    shrinkWrap: true,
                    itemCount: entries.length,
                    separatorBuilder: (_, _) => Divider(
                      height: 1,
                      color: colorScheme.outlineVariant.withValues(alpha: 0.45),
                    ),
                    itemBuilder: (context, index) {
                      final entry = entries[index];
                      final isDep = entry.isDeposit;
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 2,
                          vertical: 2,
                        ),
                        leading: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: (isDep
                                    ? AppColors.income
                                    : AppColors.expense)
                                .withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isDep
                                ? Icons.arrow_downward_rounded
                                : Icons.arrow_upward_rounded,
                            size: 18,
                            color:
                                isDep ? AppColors.income : AppColors.expense,
                          ),
                        ),
                        title: Text(
                          entry.note.isNotEmpty
                              ? entry.note
                              : (isDep ? 'Setor Tabungan' : 'Tarik Tabungan'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          entry.linkedTransactionId != null
                              ? '${Formatters.shortDateId(entry.date)} • Terhubung Saldo'
                              : Formatters.shortDateId(entry.date),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        trailing: Text(
                          '${isDep ? '+' : '-'}${Formatters.rupiah(entry.amount)}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color:
                                isDep ? AppColors.income : AppColors.expense,
                          ),
                        ),
                      );
                    },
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
