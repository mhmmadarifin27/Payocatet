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
    final colorScheme = theme.colorScheme;
    final provider = context.watch<FinanceProvider>();
    final items = provider.recurringTransactions;

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLow,
      appBar: AppBar(
        backgroundColor: colorScheme.surfaceContainerLow,
        title: const Text('Transaksi Rutin'),
        actions: [
          IconButton(
            tooltip: 'Periksa jadwal jatuh tempo sekarang',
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
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Jadwal Baru'),
      ),
      body: items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.autorenew_rounded,
                      size: 56,
                      color: colorScheme.primary.withValues(alpha: 0.7),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Belum ada transaksi rutin',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Tambahkan kos, internet, langganan, atau gaji bulanan agar tercatat otomatis saat jatuh tempo.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = items[index];
                final cat = provider.categoryById(item.categoryId);
                final accent = cat?.color ?? const Color(0xFF64748B);
                final isIncome = item.type == TransactionType.income;

                return Container(
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.55),
                    ),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => _openForm(context, existing: item),
                    onLongPress: () => _confirmDelete(context, item),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: accent.withValues(
                                alpha: item.isActive ? 0.14 : 0.07,
                              ),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              cat?.icon ?? Icons.autorenew_rounded,
                              color: item.isActive
                                  ? accent
                                  : colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        item.note.isNotEmpty
                                            ? item.note
                                            : (cat?.name ?? 'Transaksi Rutin'),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style:
                                            theme.textTheme.bodyLarge?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          color: item.isActive
                                              ? null
                                              : colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: colorScheme
                                            .surfaceContainerHighest,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        item.frequency.label,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${isIncome ? '+' : '-'}${Formatters.rupiah(item.amount)} • ${item.paymentMethod}',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: isIncome
                                        ? AppColors.income
                                        : AppColors.expense,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.isActive
                                      ? 'Berikutnya: ${Formatters.shortDateId(item.nextRunDate)}'
                                      : 'Dijeda',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Switch(
                                value: item.isActive,
                                onChanged: (val) => provider
                                    .toggleRecurringActive(item, val),
                              ),
                              IconButton(
                                tooltip: 'Hapus jadwal',
                                visualDensity: VisualDensity.compact,
                                onPressed: () => _confirmDelete(context, item),
                                icon: Icon(
                                  Icons.delete_outline_rounded,
                                  size: 18,
                                  color: colorScheme.error,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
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
    final provider = context.watch<FinanceProvider>();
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
              Text(
                _isEditing ? 'Edit Jadwal Rutin' : 'Tambah Jadwal Rutin',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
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
                label: Text('Tanggal Mulai: ${Formatters.shortDateId(_startDate)}'),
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
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.check_rounded),
                label: Text(_isEditing ? 'Simpan Perubahan' : 'Simpan Jadwal'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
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
