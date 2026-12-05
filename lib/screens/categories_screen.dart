import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_icons.dart';
import '../core/constants/app_theme_palette.dart';
import '../models/category_model.dart';
import '../models/transaction_type.dart';
import '../providers/finance_provider.dart';
import '../repositories/finance_repository.dart';
import '../widgets/category_icon_badge.dart';
import '../widgets/keyboard_inset_padding.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();
  final _nameController = TextEditingController();

  TransactionType _selectedType = TransactionType.expense;
  bool _showEditorCard = false;
  CategoryModel? _editingCategory;
  String _iconKey = 'emoji:🍔';
  String _colorHex = '#F5B800';
  int _selectedIconGroupIndex = 0;

  @override
  void dispose() {
    _scrollController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _scrollToTop() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  int _groupIndexForKey(String key) {
    for (var i = 0; i < AppIcons.pickerGroups.length; i++) {
      if (AppIcons.pickerGroups[i].keys.contains(key)) {
        return i;
      }
    }
    return 0;
  }

  void _startNewCategory() {
    final defaultKey = _selectedType == TransactionType.expense
        ? 'emoji:🍔'
        : 'emoji:💰';
    setState(() {
      _showEditorCard = true;
      _editingCategory = null;
      _nameController.clear();
      _iconKey = defaultKey;
      _selectedIconGroupIndex = _groupIndexForKey(defaultKey);
      _colorHex = AppColors.categoryPaletteHex[2]; // Golden Yellow
    });
    _scrollToTop();
  }

  void _startEditCategory(CategoryModel cat) {
    setState(() {
      _showEditorCard = true;
      _editingCategory = cat;
      _selectedType = cat.type;
      _nameController.text = cat.name;
      _iconKey = cat.iconKey;
      _selectedIconGroupIndex = _groupIndexForKey(cat.iconKey);
      _colorHex = cat.colorHex;
    });
    _scrollToTop();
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
    final accent = context.accent;
    final provider = context.watch<FinanceProvider>();
    final active = provider.activeCategories(type: _selectedType);
    final archived = provider.archivedCategories(type: _selectedType);
    final previewColor = AppColors.fromHex(_colorHex);
    final iconGroups = AppIcons.pickerGroups;
    final activeGroup = iconGroups[
        _selectedIconGroupIndex.clamp(0, iconGroups.length - 1)];

    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: const Text('Kelola Kategori'),
        centerTitle: true,
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Tambah Kategori',
        onPressed: _startNewCategory,
        backgroundColor: accent.primary,
        foregroundColor: accent.onPrimary,
        elevation: 4,
        shape: const CircleBorder(),
        child: const Icon(Icons.add_rounded, size: 28),
      ),
      body: ListView(
        controller: _scrollController,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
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
                border: Border.all(color: accent.primary, width: 1.5),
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
                      child: CategoryIconBadge(
                        iconKey: _iconKey,
                        color: previewColor,
                        size: 62,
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
                      'Pilih Emoji & Ikon',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Tab kelompok emoji (Makanan, Transport, Belanja, Tagihan, Hiburan, Kesehatan, Keuangan, Ilustrasi)
                    SizedBox(
                      height: 34,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: iconGroups.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 6),
                        itemBuilder: (context, index) {
                          final group = iconGroups[index];
                          final selected = index == _selectedIconGroupIndex;
                          return InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: () =>
                                setState(() => _selectedIconGroupIndex = index),
                            child: Container(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(
                                color: selected
                                    ? accent.activePillBg(
                                        Theme.of(context).brightness ==
                                            Brightness.dark,
                                      )
                                    : colorScheme.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: selected
                                      ? accent.activePillBg(
                                          Theme.of(context).brightness ==
                                              Brightness.dark,
                                        )
                                      : colorScheme.outlineVariant,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                group.shortLabel,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: selected
                                      ? accent.activePillFg(
                                          Theme.of(context).brightness ==
                                              Brightness.dark,
                                        )
                                      : colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Grid 4 kolom emoji & ikon (gaya referensi Gambar 2)
                    Container(
                      height: 224,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: colorScheme.outlineVariant
                              .withValues(alpha: 0.65),
                        ),
                      ),
                      child: GridView.builder(
                        itemCount: activeGroup.keys.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: 1,
                        ),
                        itemBuilder: (context, index) {
                          final key = activeGroup.keys[index];
                          final selected = key == _iconKey;
                          return InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => setState(() => _iconKey = key),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 140),
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: selected
                                    ? accent.soft
                                    : colorScheme.surfaceContainerLowest,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: selected
                                      ? accent.primary
                                      : colorScheme.outlineVariant
                                          .withValues(alpha: 0.45),
                                  width: selected ? 2.2 : 1,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: CategoryIconBadge(
                                iconKey: key,
                                color: previewColor,
                                size: 46,
                                isCircular: false,
                                showShadow: false,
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
                    leading: CategoryIconBadge(
                      iconKey: cat.iconKey,
                      color: cat.color,
                      size: 42,
                      showShadow: false,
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
                    leading: CategoryIconBadge(
                      iconKey: cat.iconKey,
                      color: cat.color,
                      size: 40,
                      muted: true,
                      showShadow: false,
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
          const KeyboardInsetSpacer(),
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
