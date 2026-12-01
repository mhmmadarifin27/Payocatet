import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_icons.dart';
import '../models/category_model.dart';
import '../models/transaction_type.dart';
import '../providers/finance_provider.dart';
import '../repositories/finance_repository.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  TransactionType _selectedType = TransactionType.expense;

  Future<void> _openCategorySheet({CategoryModel? existing}) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _CategoryFormSheet(
        initialType: existing?.type ?? _selectedType,
        existing: existing,
      ),
    );
  }

  Future<void> _confirmDeleteOrArchive(CategoryModel category) async {
    final provider = context.read<FinanceProvider>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Hapus "${category.name}"?'),
        content: const Text(
          'Jika kategori sudah pernah dipakai pada transaksi, kategori akan diarsipkan (soft delete) agar histori transaksi lama tetap aman.',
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
            child: const Text('Lanjutkan'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final outcome = await provider.deleteOrArchiveCategory(category.id);
    if (!mounted) return;

    final message = outcome == CategoryDeleteOutcome.archived
        ? '"${category.name}" diarsipkan agar histori transaksi tetap utuh'
        : '"${category.name}" dihapus permanen';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final provider = context.watch<FinanceProvider>();
    final active = provider.activeCategories(type: _selectedType);
    final archived = provider.archivedCategories(type: _selectedType);

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLow,
      appBar: AppBar(
        backgroundColor: colorScheme.surfaceContainerLow,
        title: const Text('Kelola Kategori'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openCategorySheet(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Kategori Baru'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          SegmentedButton<TransactionType>(
            segments: const [
              ButtonSegment(
                value: TransactionType.expense,
                label: Text('Pengeluaran'),
                icon: Icon(Icons.arrow_upward_rounded, size: 18),
              ),
              ButtonSegment(
                value: TransactionType.income,
                label: Text('Pemasukan'),
                icon: Icon(Icons.arrow_downward_rounded, size: 18),
              ),
            ],
            selected: {_selectedType},
            onSelectionChanged: (values) {
              setState(() => _selectedType = values.first);
            },
          ),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              'Kategori Aktif (${active.length})',
              style: theme.textTheme.labelLarge?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (active.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.55),
                ),
              ),
              child: Text(
                'Belum ada kategori aktif untuk ${_selectedType.label.toLowerCase()}.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else
            Container(
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.55),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (var i = 0; i < active.length; i++) ...[
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      leading: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: active[i].color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(
                          active[i].icon,
                          color: active[i].color,
                          size: 21,
                        ),
                      ),
                      title: Text(
                        active[i].name,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Edit kategori',
                            onPressed: () =>
                                _openCategorySheet(existing: active[i]),
                            icon: const Icon(Icons.edit_outlined, size: 20),
                          ),
                          IconButton(
                            tooltip: 'Hapus atau arsipkan',
                            onPressed: () => _confirmDeleteOrArchive(active[i]),
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              size: 20,
                              color: colorScheme.error,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (i < active.length - 1)
                      Divider(
                        height: 1,
                        indent: 68,
                        endIndent: 14,
                        color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                      ),
                  ],
                ],
              ),
            ),
          if (archived.isNotEmpty) ...[
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text(
                'Diarsipkan (${archived.length})',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.55),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (var i = 0; i < archived.length; i++) ...[
                    ListTile(
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: archived[i].color.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          archived[i].icon,
                          color: archived[i].color.withValues(alpha: 0.7),
                          size: 20,
                        ),
                      ),
                      title: Text(
                        archived[i].name,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      subtitle: const Text('Disembunyikan dari form input baru'),
                      trailing: TextButton(
                        onPressed: () async {
                          await provider.restoreCategory(archived[i].id);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '"${archived[i].name}" dipulihkan',
                                  ),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                          }
                        },
                        child: const Text('Pulihkan'),
                      ),
                    ),
                    if (i < archived.length - 1)
                      Divider(
                        height: 1,
                        indent: 64,
                        endIndent: 14,
                        color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CategoryFormSheet extends StatefulWidget {
  const _CategoryFormSheet({
    required this.initialType,
    this.existing,
  });

  final TransactionType initialType;
  final CategoryModel? existing;

  @override
  State<_CategoryFormSheet> createState() => _CategoryFormSheetState();
}

class _CategoryFormSheetState extends State<_CategoryFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late TransactionType _type;
  late String _iconKey;
  late String _colorHex;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final cat = widget.existing;
    _type = cat?.type ?? widget.initialType;
    _nameController = TextEditingController(text: cat?.name ?? '');
    _iconKey = cat?.iconKey ??
        (_type == TransactionType.expense ? 'shopping_bag' : 'payments');
    _colorHex = cat?.colorHex ?? AppColors.categoryPaletteHex.first;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final provider = context.read<FinanceProvider>();
    final category = CategoryModel(
      id: widget.existing?.id ?? '',
      name: _nameController.text.trim(),
      type: _type,
      iconKey: _iconKey,
      colorHex: _colorHex,
      isArchived: widget.existing?.isArchived ?? false,
      createdAt: widget.existing?.createdAt,
    );
    await provider.saveCategory(category);
    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              _isEditing
                  ? 'Kategori "${category.name}" diperbarui'
                  : 'Kategori "${category.name}" ditambahkan',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final previewColor = AppColors.fromHex(_colorHex);
    final iconKeys = AppIcons.keys;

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
                _isEditing ? 'Edit Kategori' : 'Tambah Kategori',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: Column(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: previewColor.withValues(alpha: 0.16),
                        shape: BoxShape.circle,
                        border: Border.all(color: previewColor, width: 2),
                      ),
                      child: Icon(
                        AppIcons.resolve(_iconKey),
                        color: previewColor,
                        size: 30,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _nameController.text.trim().isEmpty
                          ? 'Pratinjau Kategori'
                          : _nameController.text.trim(),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _nameController,
                maxLength: 25,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Nama Kategori',
                  hintText: 'Mis. Kos, Olahraga, Investasi...',
                  prefixIcon: Icon(Icons.label_outline_rounded),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nama kategori tidak boleh kosong';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Text(
                'Pilih Warna',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: AppColors.categoryPaletteHex.map((hex) {
                  final color = AppColors.fromHex(hex);
                  final selected =
                      hex.toUpperCase() == _colorHex.toUpperCase();
                  return GestureDetector(
                    onTap: () => setState(() => _colorHex = hex),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected
                              ? colorScheme.onSurface
                              : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                      child: selected
                          ? const Icon(
                              Icons.check_rounded,
                              color: Colors.white,
                              size: 18,
                            )
                          : null,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
              Text(
                'Pilih Ikon',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 180,
                child: GridView.builder(
                  itemCount: iconKeys.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 6,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                  ),
                  itemBuilder: (context, index) {
                    final key = iconKeys[index];
                    final selected = key == _iconKey;
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => setState(() => _iconKey = key),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        decoration: BoxDecoration(
                          color: selected
                              ? previewColor.withValues(alpha: 0.18)
                              : colorScheme.surfaceContainerLowest,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected
                                ? previewColor
                                : colorScheme.outlineVariant
                                    .withValues(alpha: 0.45),
                          ),
                        ),
                        child: Icon(
                          AppIcons.resolve(key),
                          size: 20,
                          color: selected
                              ? previewColor
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.check_rounded),
                label: Text(_isEditing ? 'Simpan Perubahan' : 'Buat Kategori'),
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
