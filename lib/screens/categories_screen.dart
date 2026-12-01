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
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();

  TransactionType _selectedType = TransactionType.expense;
  bool _showEditorCard = false;
  CategoryModel? _editingCategory;
  String _iconKey = 'local_cafe';
  String _colorHex = '#F5B800';

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _startNewCategory() {
    setState(() {
      _showEditorCard = true;
      _editingCategory = null;
      _nameController.clear();
      _iconKey = _selectedType == TransactionType.expense
          ? 'shopping_bag'
          : 'payments';
      _colorHex = AppColors.categoryPaletteHex[2]; // Golden Yellow
    });
  }

  void _startEditCategory(CategoryModel cat) {
    setState(() {
      _showEditorCard = true;
      _editingCategory = cat;
      _selectedType = cat.type;
      _nameController.text = cat.name;
      _iconKey = cat.iconKey;
      _colorHex = cat.colorHex;
    });
  }

  void _closeEditor() {
    setState(() {
      _showEditorCard = false;
      _editingCategory = null;
    });
  }

  Future<void> _saveEditor() async {
    if (!_formKey.currentState!.validate()) return;
    final provider = context.read<FinanceProvider>();
    final category = CategoryModel(
      id: _editingCategory?.id ?? '',
      name: _nameController.text.trim(),
      type: _selectedType,
      iconKey: _iconKey,
      colorHex: _colorHex,
      isArchived: _editingCategory?.isArchived ?? false,
      createdAt: _editingCategory?.createdAt,
    );
    await provider.saveCategory(category);
    if (!mounted) return;
    final wasEdit = _editingCategory != null;
    _closeEditor();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            wasEdit
                ? 'Kategori "${category.name}" diperbarui'
                : 'Kategori "${category.name}" ditambahkan',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _confirmDeleteOrArchive(CategoryModel category) async {
    final provider = context.read<FinanceProvider>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Arsipkan / Hapus "${category.name}"?'),
        content: const Text(
          'Jika kategori sudah pernah dipakai transaksi, kategori akan diarsipkan (soft delete) agar riwayat lama tetap aman.',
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
    if (_editingCategory?.id == category.id) {
      _closeEditor();
    }
    final message = outcome == CategoryDeleteOutcome.archived
        ? '"${category.name}" diarsipkan agar riwayat tetap aman'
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
    final previewColor = AppColors.fromHex(_colorHex);
    final iconKeys = AppIcons.keys;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Kategori'),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: _startNewCategory,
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
                  child: _CatTypeTab(
                    label: 'Pengeluaran',
                    isSelected: _selectedType == TransactionType.expense,
                    onTap: () => setState(() {
                      _selectedType = TransactionType.expense;
                      _showEditorCard = false;
                    }),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: _CatTypeTab(
                    label: 'Pemasukan',
                    isSelected: _selectedType == TransactionType.income,
                    onTap: () => setState(() {
                      _selectedType = TransactionType.income;
                      _showEditorCard = false;
                    }),
                  ),
                ),
              ],
            ),
          ),

          // Kartu Inline Edit / Tambah Kategori (sesuai Layar 6 PDF)
          if (_showEditorCard) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.goldenYellow, width: 1.5),
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Text(
                          _editingCategory != null
                              ? 'Edit Kategori'
                              : 'Tambah Kategori',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          tooltip: 'Tutup',
                          visualDensity: VisualDensity.compact,
                          onPressed: _closeEditor,
                          icon: const Icon(Icons.close_rounded, size: 20),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          color: previewColor,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          AppIcons.resolve(_iconKey),
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _nameController,
                      maxLength: 25,
                      decoration: const InputDecoration(
                        labelText: 'Nama Kategori',
                        hintText: 'Mis. Ngopi & Jajan',
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Nama kategori tidak boleh kosong';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Pilih Ikon',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 48,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: iconKeys.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final key = iconKeys[index];
                          final selected = key == _iconKey;
                          return InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => setState(() => _iconKey = key),
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppColors.softCream
                                    : colorScheme.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: selected
                                      ? AppColors.goldenYellow
                                      : colorScheme.outlineVariant,
                                  width: selected ? 1.8 : 1,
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
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 46,
                      child: FilledButton(
                        onPressed: _saveEditor,
                        child: Text(
                          _editingCategory != null
                              ? 'Simpan Kategori'
                              : 'Tambah Kategori',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: 18),
          Text(
            'Kategori Aktif (${active.length})',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          if (active.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: colorScheme.outlineVariant),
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
            ...active.map((cat) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.7),
                    ),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: cat.color.withValues(alpha: 0.16),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(cat.icon, color: cat.color, size: 20),
                    ),
                    title: Text(
                      cat.name,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Edit kategori',
                          onPressed: () => _startEditCategory(cat),
                          icon: const Icon(Icons.edit_rounded, size: 20),
                        ),
                        IconButton(
                          tooltip: 'Arsipkan / hapus',
                          onPressed: () => _confirmDeleteOrArchive(cat),
                          icon: const Icon(Icons.archive_outlined, size: 20),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),

          if (archived.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              'Diarsipkan (${archived.length})',
              style: theme.textTheme.titleSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            ...archived.map((cat) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: colorScheme.outlineVariant),
                  ),
                  child: ListTile(
                    leading: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: cat.color.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        cat.icon,
                        color: cat.color.withValues(alpha: 0.65),
                        size: 19,
                      ),
                    ),
                    title: Text(
                      cat.name,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    trailing: TextButton(
                      onPressed: () async {
                        await provider.restoreCategory(cat.id);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(
                                content: Text('"${cat.name}" dipulihkan'),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                        }
                      },
                      child: const Text(
                        'Pulihkan',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _CatTypeTab extends StatelessWidget {
  const _CatTypeTab({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.charcoalDark : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: isSelected ? Colors.white : colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
