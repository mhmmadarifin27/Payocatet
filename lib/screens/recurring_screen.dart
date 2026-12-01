import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/payment_methods.dart';
import '../core/utils/formatters.dart';
import '../models/recurring_model.dart';
import '../models/transaction_type.dart';
import '../providers/finance_provider.dart';

class RecurringScreen extends StatelessWidget {
  const RecurringScreen({super.key});

  Future<void> _openForm(
    BuildContext context, {
    RecurringTransaction? existing,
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
      builder: (_) => _RecurringFormSheet(existing: existing),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    RecurringTransaction item,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Jadwal Rutin?'),
        content: const Text(
          'Jadwal otomatis akan dihentikan. Transaksi lama yang sudah tercatat sebelumnya tetap aman di histori.',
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

    if (confirmed == true && context.mounted) {
      await context.read<FinanceProvider>().deleteRecurring(item.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Jadwal rutin dihapus'),
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;
    final provider = context.watch<FinanceProvider>();
    final items = provider.recurringTransactions;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaksi Rutin'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Periksa jatuh tempo sekarang',
            onPressed: () async {
              final count = await provider.runRecurringCatchUp();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(
                    content: Text(
                      count > 0
                          ? '$count transaksi rutin jatuh tempo berhasil dicatat'
                          : 'Semua jadwal rutin sudah mutakhir',
                    ),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
            },
            icon: const Icon(Icons.sync_rounded),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () => _openForm(context),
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
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 36),
        children: [
          // Banner Informasi Soft Cream (#FEF3C7) sesuai Layar 7 PDF
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.goldenYellow.withValues(alpha: 0.14)
                  : AppColors.softCream,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.goldenYellow.withValues(alpha: 0.55),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.event_repeat_rounded,
                  size: 22,
                  color: isDark ? AppColors.goldenYellow : AppColors.charcoalDark,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Otomatis dicatat saat tanggal jatuh tempo tiba tanpa duplikasi.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : AppColors.charcoalDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (items.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 44),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.autorenew_rounded,
                    size: 52,
                    color: AppColors.goldenYellowDeep,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Belum ada transaksi rutin',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Tambahkan kos, paket internet, langganan, atau gaji bulanan lewat tombol + di pojok kanan atas.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            )
          else
            ...items.map((item) {
              final cat = provider.categoryById(item.categoryId);
              final isIncome = item.type == TransactionType.income;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Container(
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.7),
                    ),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => _openForm(context, existing: item),
                    onLongPress: () => _confirmDelete(context, item),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: item.isActive
                                  ? AppColors.goldenYellow
                                  : colorScheme.surfaceContainerHighest,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              cat?.icon ?? Icons.autorenew_rounded,
                              color: item.isActive
                                  ? AppColors.charcoalDark
                                  : colorScheme.onSurfaceVariant,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.note.isNotEmpty
                                      ? item.note
                                      : (cat?.name ?? 'Transaksi Rutin'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: item.isActive
                                        ? null
                                        : colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${isIncome ? '+' : ''}${Formatters.rupiah(item.amount)} • ${item.frequency.label}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: isIncome
                                        ? AppColors.income
                                        : colorScheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.isActive
                                      ? 'Berikutnya: ${Formatters.shortDateId(item.nextRunDate)}'
                                      : 'Dijeda',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: item.isActive,
                            onChanged: (val) =>
                                provider.toggleRecurringActive(item, val),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _RecurringFormSheet extends StatefulWidget {
  const _RecurringFormSheet({this.existing});

  final RecurringTransaction? existing;

  @override
  State<_RecurringFormSheet> createState() => _RecurringFormSheetState();
}

class _RecurringFormSheetState extends State<_RecurringFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;

  late TransactionType _type;
  late RecurringFrequency _frequency;
  late DateTime _startDate;
  late String _paymentMethod;
  late bool _isActive;
  String? _categoryId;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final item = widget.existing;
    _type = item?.type ?? TransactionType.expense;
    _frequency = item?.frequency ?? RecurringFrequency.monthly;
    _startDate = Formatters.stripTime(item?.startDate ?? DateTime.now());
    _paymentMethod = item?.paymentMethod ?? PaymentMethods.transfer;
    _isActive = item?.isActive ?? true;
    _categoryId = item?.categoryId;
    _amountController = TextEditingController(
      text: item != null ? Formatters.formatNumber(item.amount) : '',
    );
    _noteController = TextEditingController(text: item?.note ?? '');
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null && mounted) {
      setState(() => _startDate = Formatters.stripTime(picked));
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final provider = context.read<FinanceProvider>();
    final cats = provider.activeCategories(type: _type);
    final selectedCatId =
        _categoryId ?? (cats.isNotEmpty ? cats.first.id : null);
    if (selectedCatId == null) return;

    final existing = widget.existing;
    final recurring = RecurringTransaction(
      id: existing?.id ?? '',
      categoryId: selectedCatId,
      type: _type,
      amount: Formatters.parseAmount(_amountController.text),
      note: _noteController.text.trim(),
      paymentMethod: _paymentMethod,
      frequency: _frequency,
      startDate: _startDate,
      nextRunDate: existing != null &&
              Formatters.dateOnly(existing.startDate) ==
                  Formatters.dateOnly(_startDate) &&
              existing.frequency == _frequency
          ? existing.nextRunDate
          : _startDate,
      isActive: _isActive,
      createdAt: existing?.createdAt,
    );

    final generated = await provider.saveRecurring(recurring);
    if (!mounted) return;
    Navigator.of(context).pop();

    final msg = generated > 0
        ? 'Jadwal tersimpan & $generated transaksi jatuh tempo langsung dicatat'
        : (_isEditing ? 'Jadwal rutin diperbarui' : 'Jadwal rutin ditambahkan');
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final provider = context.read<FinanceProvider>();
    final cats = provider.activeCategories(type: _type);
    if (cats.isNotEmpty && !cats.any((c) => c.id == _categoryId)) {
      _categoryId = cats.first.id;
    }

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(
                    _isEditing ? 'Edit Jadwal Rutin' : 'Tambah Jadwal Rutin',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  if (_isEditing)
                    IconButton(
                      tooltip: 'Hapus jadwal',
                      onPressed: () async {
                        await context
                            .read<FinanceProvider>()
                            .deleteRecurring(widget.existing!.id);
                        if (context.mounted) Navigator.of(context).pop();
                      },
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: colorScheme.error,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              SegmentedButton<TransactionType>(
                segments: const [
                  ButtonSegment(
                    value: TransactionType.expense,
                    label: Text('Pengeluaran'),
                  ),
                  ButtonSegment(
                    value: TransactionType.income,
                    label: Text('Pemasukan'),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (values) {
                  setState(() {
                    _type = values.first;
                    final nextCats = provider.activeCategories(type: _type);
                    _categoryId =
                        nextCats.isNotEmpty ? nextCats.first.id : null;
                  });
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                inputFormatters: [ThousandsSeparatorInputFormatter()],
                decoration: const InputDecoration(
                  labelText: 'Nominal Rutin',
                  prefixText: 'Rp ',
                ),
                validator: (val) {
                  if (Formatters.parseAmount(val ?? '') <= 0) {
                    return 'Nominal harus lebih dari Rp 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _categoryId,
                decoration: const InputDecoration(labelText: 'Kategori'),
                items: cats
                    .map(
                      (c) => DropdownMenuItem(
                        value: c.id,
                        child: Row(
                          children: [
                            Icon(c.icon, size: 18, color: c.color),
                            const SizedBox(width: 8),
                            Text(c.name),
                          ],
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (val) => setState(() => _categoryId = val),
              ),
              const SizedBox(height: 14),
              Text(
                'Frekuensi',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: RecurringFrequency.values.map((freq) {
                  return ChoiceChip(
                    label: Text(freq.label),
                    selected: _frequency == freq,
                    onSelected: (_) => setState(() => _frequency = freq),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: _pickStartDate,
                icon: const Icon(Icons.event_rounded, size: 18),
                label: Text(
                  'Tanggal Mulai: ${Formatters.shortDateId(_startDate)}',
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                children: PaymentMethods.all.map((method) {
                  return ChoiceChip(
                    label: Text(method),
                    selected: _paymentMethod == method,
                    onSelected: (_) => setState(() => _paymentMethod = method),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _noteController,
                maxLength: 60,
                decoration: const InputDecoration(
                  labelText: 'Catatan (mis. Bayar kos, Gaji bulanan)',
                  prefixIcon: Icon(Icons.notes_rounded),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Aktifkan jadwal otomatis'),
                value: _isActive,
                onChanged: (v) => setState(() => _isActive = v),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 50,
                child: FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.check_rounded),
                  label: Text(
                    _isEditing ? 'Simpan Perubahan' : 'Simpan Jadwal',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
