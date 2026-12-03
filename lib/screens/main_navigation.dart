import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../providers/auth_provider.dart';
import '../providers/finance_provider.dart';
import '../widgets/transaction_form_sheet.dart';
import 'activity_screen.dart';
import 'home_screen.dart';
import 'settings_screen.dart';
import 'stats_screen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;
  final Set<int> _visitedTabs = {0};

  void _selectTab(int index) {
    setState(() {
      _currentIndex = index;
      _visitedTabs.add(index);
    });
  }

  Widget _buildTab(int index) {
    if (!_visitedTabs.contains(index)) {
      return const SizedBox.shrink();
    }
    return switch (index) {
      0 => HomeScreen(onOpenActivity: () => _selectTab(1)),
      1 => const ActivityScreen(),
      2 => const StatsScreen(),
      _ => const SettingsScreen(),
    };
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final auth = context.read<AuthProvider>();
      final finance = context.read<FinanceProvider>();
      if (auth.isCloudEnabled && auth.user != null) {
        finance.syncProfileFromAuth(
          name: auth.displayName,
          email: auth.email,
        );
      }
      final generated = await finance.ensureInitialized();
      if (generated > 0 && mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('$generated transaksi rutin otomatis dicatat'),
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final barBg = isDark ? AppColors.darkSurface : Colors.white;
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : AppColors.cardBorderLight;

    return Scaffold(
      // Mencegah 4 tab di IndexedStack ikut resize & repaint tiap frame saat keyboard sistem muncul
      resizeToAvoidBottomInset: false,
      body: IndexedStack(
        index: _currentIndex,
        children: [
          RepaintBoundary(child: _buildTab(0)),
          RepaintBoundary(child: _buildTab(1)),
          RepaintBoundary(child: _buildTab(2)),
          RepaintBoundary(child: _buildTab(3)),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: SizedBox(
          height: 80,
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              // Latar bar bawah (tinggi 64px, sisakan 16px di atas untuk tombol CATAT menonjol)
              Container(
                height: 64,
                decoration: BoxDecoration(
                  color: barBg,
                  border: Border(top: BorderSide(color: borderColor)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06),
                      blurRadius: 14,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _NavTabButton(
                        icon: Icons.home_outlined,
                        activeIcon: Icons.home_rounded,
                        label: 'Beranda',
                        isSelected: _currentIndex == 0,
                        onTap: () => _selectTab(0),
                      ),
                    ),
                    Expanded(
                      child: _NavTabButton(
                        icon: Icons.format_list_bulleted_rounded,
                        activeIcon: Icons.view_list_rounded,
                        label: 'Aktivitas',
                        isSelected: _currentIndex == 1,
                        onTap: () => _selectTab(1),
                      ),
                    ),
                    const SizedBox(width: 78),
                    Expanded(
                      child: _NavTabButton(
                        icon: Icons.insert_chart_outlined_rounded,
                        activeIcon: Icons.bar_chart_rounded,
                        label: 'Statistik',
                        isSelected: _currentIndex == 2,
                        onTap: () => _selectTab(2),
                      ),
                    ),
                    Expanded(
                      child: _NavTabButton(
                        icon: Icons.person_outline_rounded,
                        activeIcon: Icons.person_rounded,
                        label: 'Profil',
                        isSelected: _currentIndex == 3,
                        onTap: () => _selectTab(3),
                      ),
                    ),
                  ],
                ),
              ),
              // Tombol bulat menonjol CATAT di tengah (berada 100% dalam batas hit-test 80px)
              Positioned(
                top: 0,
                child: GestureDetector(
                  onTap: () => showTransactionFormSheet(context),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: AppColors.goldenYellow,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: barBg,
                            width: 3,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color:
                                  AppColors.goldenYellow.withValues(alpha: 0.45),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.edit_note_rounded,
                          size: 28,
                          color: AppColors.charcoalDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'CATAT',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.4,
                          color: isDark
                              ? AppColors.goldenYellow
                              : AppColors.charcoalDark,
                        ),
                      ),
                    ],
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

class _NavTabButton extends StatelessWidget {
  const _NavTabButton({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeColor = isDark ? AppColors.goldenYellow : AppColors.charcoalDark;
    final inactiveColor =
        isDark ? Colors.white.withValues(alpha: 0.5) : AppColors.mutedText;

    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isSelected ? activeIcon : icon,
            size: 23,
            color: isSelected ? activeColor : inactiveColor,
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
              color: isSelected ? activeColor : inactiveColor,
            ),
          ),
        ],
      ),
    );
  }
}
