import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_theme_palette.dart';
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
    if (_currentIndex == index) return;
    HapticFeedback.selectionClick();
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
      bottomNavigationBar: _CurvedAnimatedNavBar(
        currentIndex: _currentIndex,
        onSelectTab: _selectTab,
        onTapCenter: () => showTransactionFormSheet(context),
      ),
    );
  }
}

/// Navbar bawah bergaya *floating curved dock* dengan latar warna mengikuti tema aktif,
/// bayangan konsentris yang pas di belakang tombol tengah, dan animasi klik di tiap tab.
class _CurvedAnimatedNavBar extends StatelessWidget {
  const _CurvedAnimatedNavBar({
    required this.currentIndex,
    required this.onSelectTab,
    required this.onTapCenter,
  });

  final int currentIndex;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onTapCenter;

  static const double _dockHeight = 84;
  static const double _barTop = 18;
  static const double _cornerRadius = 26;
  static const double _orbTop = 6;
  static const double _orbSize = 52;
  static const double _orbCenterY = _orbTop + (_orbSize / 2); // 32.0 persis

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = context.accent;

    // Latar dock menyesuaikan warna tema aktif (bukan hitam polos)
    final dockTopColor = isDark
        ? Color.lerp(const Color(0xFF23232E), accent.primary, 0.34)!
        : Color.lerp(accent.primary, Colors.white, 0.06)!;
    final dockBottomColor = isDark
        ? Color.lerp(const Color(0xFF171720), accent.deep, 0.42)!
        : Color.lerp(accent.primary, accent.deep, 0.24)!;
    final rimColor = isDark
        ? accent.darkAccent.withValues(alpha: 0.22)
        : Colors.white.withValues(alpha: accent.isLightForeground ? 0.24 : 0.44);
    final dockShadowColor = isDark
        ? Colors.black.withValues(alpha: 0.48)
        : accent.deep.withValues(alpha: 0.28);

    final activeFg = isDark ? Colors.white : accent.onPrimary;
    final inactiveFg = activeFg.withValues(alpha: isDark ? 0.56 : 0.60);
    final tabGlowBg = isDark
        ? accent.darkAccent.withValues(alpha: 0.22)
        : (accent.isLightForeground
            ? Colors.white.withValues(alpha: 0.20)
            : Colors.white.withValues(alpha: 0.38));
    final indicatorColor = isDark ? accent.darkAccent : accent.onPrimary;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        child: SizedBox(
          height: _dockHeight,
          child: Stack(
            alignment: Alignment.bottomCenter,
            clipBehavior: Clip.none,
            children: [
              // Bentuk dock melengkung cembung ke atas di bagian tengah
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _CurvedDockPainter(
                      topColor: dockTopColor,
                      bottomColor: dockBottomColor,
                      rimColor: rimColor,
                      shadowColor: dockShadowColor,
                      orbCenterY: _orbCenterY,
                      orbHighlightColor: isDark
                          ? accent.primary.withValues(alpha: 0.22)
                          : (accent.isLightForeground
                              ? Colors.white.withValues(alpha: 0.16)
                              : Colors.black.withValues(alpha: 0.08)),
                      barTop: _barTop,
                      cornerRadius: _cornerRadius,
                    ),
                  ),
                ),
              ),

              // 4 Tab Navigasi Kiri & Kanan (masing-masing punya glow tepat di tengah ikon)
              Positioned(
                top: _barTop,
                left: 6,
                right: 6,
                bottom: 0,
                child: Row(
                  children: [
                    Expanded(
                      child: _AnimatedCurvedNavTab(
                        icon: Icons.home_outlined,
                        activeIcon: Icons.home_rounded,
                        label: 'Beranda',
                        isSelected: currentIndex == 0,
                        activeColor: activeFg,
                        inactiveColor: inactiveFg,
                        glowColor: tabGlowBg,
                        indicatorColor: indicatorColor,
                        onTap: () => onSelectTab(0),
                      ),
                    ),
                    Expanded(
                      child: _AnimatedCurvedNavTab(
                        icon: Icons.account_balance_wallet_outlined,
                        activeIcon: Icons.account_balance_wallet_rounded,
                        label: 'Aktivitas',
                        isSelected: currentIndex == 1,
                        activeColor: activeFg,
                        inactiveColor: inactiveFg,
                        glowColor: tabGlowBg,
                        indicatorColor: indicatorColor,
                        onTap: () => onSelectTab(1),
                      ),
                    ),
                    const SizedBox(width: 78),
                    Expanded(
                      child: _AnimatedCurvedNavTab(
                        icon: Icons.bar_chart_outlined,
                        activeIcon: Icons.bar_chart_rounded,
                        label: 'Statistik',
                        isSelected: currentIndex == 2,
                        activeColor: activeFg,
                        inactiveColor: inactiveFg,
                        glowColor: tabGlowBg,
                        indicatorColor: indicatorColor,
                        onTap: () => onSelectTab(2),
                      ),
                    ),
                    Expanded(
                      child: _AnimatedCurvedNavTab(
                        icon: Icons.person_outline_rounded,
                        activeIcon: Icons.person_rounded,
                        label: 'Profil',
                        isSelected: currentIndex == 3,
                        activeColor: activeFg,
                        inactiveColor: inactiveFg,
                        glowColor: tabGlowBg,
                        indicatorColor: indicatorColor,
                        onTap: () => onSelectTab(3),
                      ),
                    ),
                  ],
                ),
              ),

              // Tombol bulat tengah CATAT berada persis konsentris di dalam bukit lengkung
              Positioned(
                top: _orbTop,
                child: _AnimatedCenterOrbButton(
                  size: _orbSize,
                  labelColor: activeFg,
                  onTap: onTapCenter,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CurvedDockPainter extends CustomPainter {
  const _CurvedDockPainter({
    required this.topColor,
    required this.bottomColor,
    required this.rimColor,
    required this.shadowColor,
    required this.orbCenterY,
    required this.orbHighlightColor,
    required this.barTop,
    required this.cornerRadius,
  });

  final Color topColor;
  final Color bottomColor;
  final Color rimColor;
  final Color shadowColor;
  final double orbCenterY;
  final Color orbHighlightColor;
  final double barTop;
  final double cornerRadius;

  Path _buildDockPath(Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final r = cornerRadius;
    const hillHalfWidth = 56.0;

    return Path()
      ..moveTo(r, barTop)
      ..lineTo(cx - hillHalfWidth, barTop)
      // Lengkungan mulus simetris naik ke puncak bukit tengah (konsentris dengan tombol bulat)
      ..cubicTo(cx - 38, barTop, cx - 31, 0, cx, 0)
      ..cubicTo(cx + 31, 0, cx + 38, barTop, cx + hillHalfWidth, barTop)
      ..lineTo(w - r, barTop)
      ..quadraticBezierTo(w, barTop, w, barTop + r)
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r)
      ..lineTo(0, barTop + r)
      ..quadraticBezierTo(0, barTop, r, barTop)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildDockPath(size);

    // Bayangan lembut di bawah dock (menggunakan blur normal agar rata & halus)
    final dropShadowPaint = Paint()
      ..color = shadowColor
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    canvas.save();
    canvas.translate(0, 4);
    canvas.drawPath(path, dropShadowPaint);
    canvas.restore();

    // Isi latar dock bergradasi sesuai warna tema aktif
    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [topColor, bottomColor],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(path, bgPaint);

    // Cincin bias lembut tepat konsentris di belakang tombol bulat tengah
    canvas.save();
    canvas.clipPath(path);
    final orbCenter = Offset(size.width / 2, orbCenterY);
    final ringPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          orbHighlightColor,
          orbHighlightColor.withValues(alpha: 0.0),
        ],
        stops: const [0.45, 1.0],
      ).createShader(Rect.fromCircle(center: orbCenter, radius: 36));
    canvas.drawCircle(orbCenter, 36, ringPaint);
    canvas.restore();

    // Garis kilau tipis mengikuti siluet lengkungan
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = rimColor;
    canvas.drawPath(path, rimPaint);
  }

  @override
  bool shouldRepaint(covariant _CurvedDockPainter oldDelegate) {
    return oldDelegate.topColor != topColor ||
        oldDelegate.bottomColor != bottomColor ||
        oldDelegate.rimColor != rimColor ||
        oldDelegate.shadowColor != shadowColor ||
        oldDelegate.orbHighlightColor != orbHighlightColor;
  }
}

class _AnimatedCenterOrbButton extends StatefulWidget {
  const _AnimatedCenterOrbButton({
    required this.size,
    required this.labelColor,
    required this.onTap,
  });

  final double size;
  final Color labelColor;
  final VoidCallback onTap;

  @override
  State<_AnimatedCenterOrbButton> createState() =>
      _AnimatedCenterOrbButtonState();
}

class _AnimatedCenterOrbButtonState extends State<_AnimatedCenterOrbButton>
    with SingleTickerProviderStateMixin {
  bool _isPressed = false;
  late final AnimationController _pulseController;
  late final Animation<double> _pulseScale;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _pulseScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 1.11)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 45,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.11, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 55,
      ),
    ]).animate(_pulseController);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _handleTap() {
    HapticFeedback.lightImpact();
    _pulseController.forward(from: 0);
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = context.accent;

    // Tombol bulat kontras tegas terhadap dock bertema:
    // - Mode Gelap: bulat warna tema aktif bercahaya
    // - Mode Terang (tema gelap spt Merah/Ungu/Hijau): bulat putih bersih + ikon warna tema
    // - Mode Terang (tema terang spt Kuning/Pink/Teal): bulat charcoal gelap + ikon warna tema
    final List<Color> orbGradient;
    final Color iconColor;
    final Color borderColor;
    final Color glowColor;

    if (isDark) {
      orbGradient = [
        Color.lerp(accent.primary, Colors.white, 0.20)!,
        accent.primary,
        accent.deep,
      ];
      iconColor = accent.onPrimary;
      borderColor = Colors.white.withValues(alpha: 0.28);
      glowColor = accent.primary.withValues(alpha: _isPressed ? 0.58 : 0.42);
    } else if (accent.isLightForeground) {
      orbGradient = [Colors.white, accent.soft];
      iconColor = accent.deep;
      borderColor = Colors.white;
      glowColor = Colors.black.withValues(alpha: _isPressed ? 0.30 : 0.22);
    } else {
      orbGradient = [const Color(0xFF2B2B33), AppColors.charcoalDark];
      iconColor = accent.primary;
      borderColor = Colors.white.withValues(alpha: 0.26);
      glowColor = Colors.black.withValues(alpha: _isPressed ? 0.32 : 0.22);
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) => setState(() => _isPressed = false),
      onTapCancel: () => setState(() => _isPressed = false),
      onTap: _handleTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedScale(
            scale: _isPressed ? 0.89 : 1.0,
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOut,
            child: ScaleTransition(
              scale: _pulseScale,
              child: Container(
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: orbGradient,
                  ),
                  border: Border.all(color: borderColor, width: 1.6),
                  boxShadow: [
                    // Bayangan tepat konsentris (Offset.zero) agar pas di sekeliling tombol bulat
                    BoxShadow(
                      color: glowColor,
                      blurRadius: _isPressed ? 14 : 10,
                      spreadRadius: 0,
                      offset: Offset.zero,
                    ),
                  ],
                ),
                child: Icon(
                  Icons.edit_note_rounded,
                  size: 26,
                  color: iconColor,
                ),
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'CATAT',
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.6,
              color: widget.labelColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _AnimatedCurvedNavTab extends StatefulWidget {
  const _AnimatedCurvedNavTab({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isSelected,
    required this.activeColor,
    required this.inactiveColor,
    required this.glowColor,
    required this.indicatorColor,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isSelected;
  final Color activeColor;
  final Color inactiveColor;
  final Color glowColor;
  final Color indicatorColor;
  final VoidCallback onTap;

  @override
  State<_AnimatedCurvedNavTab> createState() => _AnimatedCurvedNavTabState();
}

class _AnimatedCurvedNavTabState extends State<_AnimatedCurvedNavTab>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bounceController;
  late final Animation<double> _scaleAnimation;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 0.85)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 22,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.85, end: 1.16)
            .chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 42,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.16, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 36,
      ),
    ]).animate(_bounceController);
  }

  @override
  void didUpdateWidget(covariant _AnimatedCurvedNavTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isSelected && widget.isSelected) {
      _bounceController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _bounceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) => setState(() => _isPressed = false),
      onTapCancel: () => setState(() => _isPressed = false),
      onTap: () {
        if (widget.isSelected) {
          _bounceController.forward(from: 0);
        }
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _isPressed ? 0.91 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Ikon + pil cahaya tepat di tengah (100% simetris di semua ukuran layar)
            SizedBox(
              width: 44,
              height: 30,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 220),
                    opacity: widget.isSelected ? 1.0 : 0.0,
                    child: AnimatedScale(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      scale: widget.isSelected ? 1.0 : 0.6,
                      child: Container(
                        width: 42,
                        height: 28,
                        decoration: BoxDecoration(
                          color: widget.glowColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  ScaleTransition(
                    scale: _scaleAnimation,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      transitionBuilder: (child, animation) => ScaleTransition(
                        scale: Tween<double>(begin: 0.78, end: 1.0).animate(
                          CurvedAnimation(
                            parent: animation,
                            curve: Curves.easeOutBack,
                          ),
                        ),
                        child: FadeTransition(opacity: animation, child: child),
                      ),
                      child: Icon(
                        widget.isSelected ? widget.activeIcon : widget.icon,
                        key: ValueKey(widget.isSelected),
                        size: 22,
                        color: widget.isSelected
                            ? widget.activeColor
                            : widget.inactiveColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 2),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: TextStyle(
                fontSize: 10.5,
                fontWeight:
                    widget.isSelected ? FontWeight.w800 : FontWeight.w600,
                color: widget.isSelected
                    ? widget.activeColor
                    : widget.inactiveColor,
              ),
              child: Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 3),
            AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              width: widget.isSelected ? 18 : 0,
              height: 3,
              decoration: BoxDecoration(
                color: widget.indicatorColor,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
