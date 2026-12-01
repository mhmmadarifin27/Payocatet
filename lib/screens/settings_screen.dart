import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/utils/formatters.dart';
import '../models/user_profile.dart';
import '../providers/auth_provider.dart';
import '../providers/finance_provider.dart';
import '../providers/theme_provider.dart';
import '../widgets/budget_dialog.dart';
import '../widgets/profile_menu_section.dart';
import 'categories_screen.dart';
import 'edit_profile_screen.dart';
import 'recurring_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _openEditProfile(
    BuildContext context,
    FinanceProvider provider,
  ) async {
    final updated = await Navigator.of(context).push<UserProfile>(
      MaterialPageRoute(
        builder: (_) => EditProfileScreen(profile: provider.profile),
      ),
    );
    if (updated != null && context.mounted) {
      provider.updateProfile(updated);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Profil berhasil diperbarui'),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  Future<void> _showBudgetDialog(
    BuildContext context,
    FinanceProvider provider,
  ) async {
    final result = await showBudgetDialog(
      context,
      initialBudget: provider.monthlyBudget,
    );
    if (result != null && context.mounted) {
      await provider.updateMonthlyBudget(result);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                result > 0
                    ? 'Budget bulanan diatur ke ${Formatters.rupiah(result)}'
                    : 'Batas budget dinonaktifkan',
              ),
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    }
  }

  void _showSupabaseInfoSheet(BuildContext context, bool isCloud) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.cloud_done_rounded,
                    color: colorScheme.primary,
                    size: 26,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    isCloud
                        ? 'Tersambung ke Supabase Cloud'
                        : 'Mode Lokal (Pengujian)',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                isCloud
                    ? 'Seluruh transaksi, kategori kustom, jadwal rutin, dan budget bulanan PayoCatet otomatis tersimpan di database PostgreSQL Supabase dengan Row Level Security (RLS).'
                    : 'Mode lokal aktif untuk pengujian offline tanpa koneksi Supabase.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () => Navigator.of(sheetContext).pop(),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('Mengerti'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari Akun?'),
        content: const Text(
          'Data keuangan kamu tetap tersimpan aman di cloud Supabase. Kamu bisa masuk kembali kapan saja.',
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
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      context.read<FinanceProvider>().resetSessionData();
      await context.read<AuthProvider>().signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final finance = context.watch<FinanceProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final authProvider = context.watch<AuthProvider>();
    final isCloud = authProvider.isCloudEnabled;
    final profile = finance.profile;
    final activeCategoryCount = finance.activeCategories().length;
    final activeRecurringCount =
        finance.recurringTransactions.where((r) => r.isActive).length;

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLow,
      appBar: AppBar(
        backgroundColor: colorScheme.surfaceContainerLow,
        title: Text(
          'Pengaturan',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          _CompactProfileCard(
            profile: profile,
            onEditTap: () => _openEditProfile(context, finance),
          ),
          const SizedBox(height: 14),
          Material(
            color: colorScheme.primaryContainer.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => _showSupabaseInfoSheet(context, isCloud),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.cloud_done_outlined,
                        color: colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isCloud
                                ? 'Supabase Cloud Sync Aktif'
                                : 'Status Penyimpanan: Mode Lokal',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isCloud
                                ? 'Data tersimpan aman & sinkron lintas HP'
                                : 'Mode offline untuk pengujian lokal',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.info_outline_rounded,
                      color: colorScheme.primary,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          ProfileMenuSection(
            title: 'Keuangan & Otomatisasi',
            children: [
              ProfileMenuItem(
                icon: Icons.track_changes_rounded,
                title: 'Budget Bulanan',
                subtitle: finance.monthlyBudget > 0
                    ? Formatters.rupiah(finance.monthlyBudget)
                    : 'Belum diatur',
                iconColor: const Color(0xFF0F766E),
                onTap: () => _showBudgetDialog(context, finance),
              ),
              ProfileMenuItem(
                icon: Icons.category_outlined,
                title: 'Kelola Kategori',
                subtitle: '$activeCategoryCount kategori aktif',
                iconColor: const Color(0xFFF59E0B),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const CategoriesScreen()),
                ),
              ),
              ProfileMenuItem(
                icon: Icons.autorenew_rounded,
                title: 'Transaksi Rutin',
                subtitle: '$activeRecurringCount jadwal otomatis aktif',
                iconColor: const Color(0xFF3B82F6),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const RecurringScreen()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ProfileMenuSection(
            title: 'Preferensi Aplikasi',
            children: [
              ProfileMenuItem(
                icon: Icons.person_outline_rounded,
                title: 'Edit Profil Akun',
                subtitle: profile.email,
                iconColor: const Color(0xFF0EA5E9),
                onTap: () => _openEditProfile(context, finance),
              ),
              ProfileToggleItem(
                icon: themeProvider.isDarkMode
                    ? Icons.dark_mode_rounded
                    : Icons.light_mode_outlined,
                title: 'Mode Gelap',
                subtitle: themeProvider.isDarkMode
                    ? 'Tema gelap aktif'
                    : 'Tema terang aktif',
                iconColor: const Color(0xFF8B5CF6),
                value: themeProvider.isDarkMode,
                onChanged: themeProvider.setDarkMode,
              ),
              ProfileMenuItem(
                icon: Icons.info_outline_rounded,
                title: 'Tentang PayoCatet',
                trailingText: 'v1.1.0',
                iconColor: const Color(0xFF64748B),
                onTap: () {
                  showAboutDialog(
                    context: context,
                    applicationName: 'PayoCatet',
                    applicationVersion: '1.1.0',
                    applicationLegalese:
                        'Aplikasi pencatat keuangan pribadi cepat, bersih, dan siap sinkronisasi Supabase.',
                  );
                },
              ),
            ],
          ),
          if (isCloud) ...[
            const SizedBox(height: 22),
            OutlinedButton.icon(
              onPressed: () => _confirmLogout(context),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Keluar Akun'),
              style: OutlinedButton.styleFrom(
                foregroundColor: colorScheme.error,
                side: BorderSide(
                  color: colorScheme.error.withValues(alpha: 0.4),
                ),
                backgroundColor:
                    colorScheme.errorContainer.withValues(alpha: 0.16),
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
          Text(
            'PayoCatet v1.1.0 • Flutter Material 3',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.75),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactProfileCard extends StatelessWidget {
  const _CompactProfileCard({
    required this.profile,
    required this.onEditTap,
  });

  final UserProfile profile;
  final VoidCallback onEditTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  profile.avatarColor,
                  profile.avatarColor.withValues(alpha: 0.75),
                ],
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              profile.initials,
              style: theme.textTheme.titleLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        profile.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (profile.isVerified) ...[
                      const SizedBox(width: 4),
                      Icon(
                        Icons.verified_rounded,
                        size: 17,
                        color: colorScheme.primary,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  profile.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                if (profile.location.isNotEmpty)
                  Text(
                    profile.location,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          IconButton.filledTonal(
            tooltip: 'Edit Profil',
            onPressed: onEditTap,
            icon: const Icon(Icons.edit_outlined, size: 19),
          ),
        ],
      ),
    );
  }
}
