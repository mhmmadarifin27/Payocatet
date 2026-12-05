import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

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

  /// Posisi slot 0..4 pada navbar bawah (default di tengah: 2 = CATAT):
  /// 0 = Beranda, 1 = Aktivitas, 2 = CATAT, 3 = Statistik, 4 = Profil.
  int _activeNavSlot = 2;
  bool _isOpeningCatat = false;
  final Set<int> _visitedTabs = {0};

  int _slotForTab(int index) => switch (index) {
        0 => 0,
        1 => 1,
        2 => 3,
        _ => 4,
      };

  void _selectTab(int index) {
    final targetSlot = _slotForTab(index);
    if (_currentIndex == index && _activeNavSlot == targetSlot) return;
    HapticFeedback.selectionClick();
    setState(() {
      _currentIndex = index;
      _activeNavSlot = targetSlot;
      _visitedTabs.add(index);
    });
  }

  Future<void> _openCatatSheet() async {
    if (_isOpeningCatat) return;
    _isOpeningCatat = true;
    HapticFeedback.lightImpact();
    try {
      if (_activeNavSlot != 2) {
        setState(() => _activeNavSlot = 2);
        // Beri waktu singkat agar animasi gelombang lengkung ke CATAT terlihat jelas
        await Future<void>.delayed(const Duration(milliseconds: 220));
        if (!mounted) return;
      }
      await showTransactionFormSheet(context);
    } finally {
      _isOpeningCatat = false;
    }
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
      bottomNavigationBar: _SlidingCurvedNavBar(
        activeSlot: _activeNavSlot,
        onTapSlot: (slot) {
          switch (slot) {
            case 0:
              _selectTab(0);
            case 1:
              _selectTab(1);
            case 2:
              _openCatatSheet();
            case 3:
              _selectTab(2);
            case 4:
              _selectTab(3);
          }
        },
      ),
    );
  }
}

class _NavItemMeta {
  const _NavItemMeta({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.isPrimaryAction = false,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isPrimaryAction;
}

/// Navbar bawah bergaya *sliding curved dock*:
/// lengkungan cembung di latar + bulatan terang belakang ikon meluncur mulus
/// berpindah mengikuti tombol mana pun yang diklik (Beranda, Aktivitas, CATAT, Statistik, Profil).
class _SlidingCurvedNavBar extends StatelessWidget {
  const _SlidingCurvedNavBar({
    required this.activeSlot,
    required this.onTapSlot,
  });

  final int activeSlot;
  final ValueChanged<int> onTapSlot;

  static const double _dockHeight = 86;
  static const double _barTop = 20;
  static const double _cornerRadius = 24;
  static const double _sidePad = 8;
  static const double _orbTop = 7;
  static const double _orbSize = 48;
  static const double _orbCenterY = _orbTop + (_orbSize / 2); // 31.0 persis

  static const List<_NavItemMeta> _items = [
    _NavItemMeta(
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      label: 'Beranda',
    ),
    _NavItemMeta(
      icon: Icons.account_balance_wallet_outlined,
      activeIcon: Icons.account_balance_wallet_rounded,
      label: 'Aktivitas',
    ),
    _NavItemMeta(
      icon: Icons.edit_note_rounded,
      activeIcon: Icons.edit_note_rounded,
      label: 'CATAT',
      isPrimaryAction: true,
    ),
    _NavItemMeta(
      icon: Icons.bar_chart_outlined,
      activeIcon: Icons.bar_chart_rounded,
      label: 'Statistik',
    ),
    _NavItemMeta(
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      label: 'Profil',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = context.accent;

    // Latar dock menyesuaikan warna tema aktif
    final dockTopColor = isDark
        ? Color.lerp(const Color(0xFF23232E), accent.primary, 0.34)!
        : Color.lerp(accent.primary, Colors.white, 0.06)!;
    final dockBottomColor = isDark
        ? Color.lerp(const Color(0xFF171720), accent.deep, 0.42)!
        : Color.lerp(accent.primary, accent.deep, 0.24)!;
    final rimColor = isDark
        ? accent.darkAccent.withValues(alpha: 0.24)
        : Colors.white.withValues(alpha: accent.isLightForeground ? 0.24 : 0.44);
    final dockShadowColor = isDark
        ? Colors.black.withValues(alpha: 0.46)
        : accent.deep.withValues(alpha: 0.26);

    final activeLabelColor = isDark ? Colors.white : accent.onPrimary;
    final inactiveColor = activeLabelColor.withValues(alpha: isDark ? 0.62 : 0.68);

    // Warna bulatan meluncur & ikon aktif di dalamnya (selalu cerah, bukan hitam)
    final List<Color> orbGradient;
    final Color orbIconColor;
    final Color orbBorderColor;
    final Color orbShadowColor;
    final Color orbAuraColor;

    if (isDark) {
      orbGradient = [
        Color.lerp(accent.primary, Colors.white, 0.20)!,
        accent.primary,
        accent.deep,
      ];
      orbIconColor = accent.onPrimary;
      orbBorderColor = Colors.white.withValues(alpha: 0.30);
      orbShadowColor = accent.primary.withValues(alpha: 0.45);
      orbAuraColor = accent.primary.withValues(alpha: 0.22);
    } else {
      orbGradient = [Colors.white, accent.soft];
      orbIconColor = accent.deep;
      orbBorderColor = Colors.white;
      orbShadowColor = accent.deep.withValues(alpha: 0.26);
      orbAuraColor = Colors.white.withValues(
        alpha: accent.isLightForeground ? 0.18 : 0.30,
      );
    }

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        child: SizedBox(
          height: _dockHeight,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final dockWidth = constraints.maxWidth;
              final usableWidth = dockWidth - (_sidePad * 2);
              final slotWidth = usableWidth / _items.length;

              return TweenAnimationBuilder<double>(
                tween: Tween<double>(end: activeSlot.toDouble()),
                duration: const Duration(milliseconds: 360),
                curve: Curves.easeOutCubic,
                builder: (context, animatedSlot, child) {
                  final centerX =
                      _sidePad + (animatedSlot + 0.5) * slotWidth;

                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // 1. Latar dock melengkung yang bukitnya ikut meluncur ke slot aktif
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _SlidingCurvedDockPainter(
                            hillCenterX: centerX,
                            orbCenterY: _orbCenterY,
                            barTop: _barTop,
                            cornerRadius: _cornerRadius,
                            topColor: dockTopColor,
                            bottomColor: dockBottomColor,
                            rimColor: rimColor,
                            shadowColor: dockShadowColor,
                            orbAuraColor: orbAuraColor,
                          ),
                        ),
                      ),

                      // 2. Bulatan bercahaya di belakang ikon aktif yang ikut berpindah mulus
                      Positioned(
                        top: _orbTop,
                        left: centerX - (_orbSize / 2),
                        child: IgnorePointer(
                          child: Container(
                            width: _orbSize,
                            height: _orbSize,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: orbGradient,
                              ),
                              border: Border.all(
                                color: orbBorderColor,
                                width: 1.6,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: orbShadowColor,
                                  blurRadius: 11,
                                  spreadRadius: 0,
                                  offset: Offset.zero,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // 3. Kelima tombol interaktif (Beranda, Aktivitas, CATAT, Statistik, Profil)
                      child!,
                    ],
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: _sidePad),
                  child: Row(
                    children: [
                      for (var i = 0; i < _items.length; i++)
                        Expanded(
                          child: _SlidingNavSlot(
                            item: _items[i],
                            isSelected: activeSlot == i,
                            orbTop: _orbTop,
                            orbSize: _orbSize,
                            activeIconColor: orbIconColor,
                            activeLabelColor: activeLabelColor,
                            inactiveColor: inactiveColor,
                            onTap: () => onTapSlot(i),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Melukis bentuk *floating dock* dengan bukit lengkung lembut (raised-cosine wave)
/// yang bebas patah di semua posisi mulai dari slot paling kiri hingga paling kanan.
class _SlidingCurvedDockPainter extends CustomPainter {
  const _SlidingCurvedDockPainter({
    required this.hillCenterX,
    required this.orbCenterY,
    required this.barTop,
    required this.cornerRadius,
    required this.topColor,
    required this.bottomColor,
    required this.rimColor,
    required this.shadowColor,
    required this.orbAuraColor,
  });

  final double hillCenterX;
  final double orbCenterY;
  final double barTop;
  final double cornerRadius;
  final Color topColor;
  final Color bottomColor;
  final Color rimColor;
  final Color shadowColor;
  final Color orbAuraColor;

  static const double _hillHalfWidth = 48.0;

  double _topY(double x) {
    final dx = (x - hillCenterX).abs();
    if (dx >= _hillHalfWidth) return barTop;
    final bump = 0.5 * (1.0 + math.cos(math.pi * dx / _hillHalfWidth));
    return barTop * (1.0 - bump);
  }

  Path _buildDockPath(Size size) {
    final w = size.width;
    final h = size.height;
    final r = cornerRadius;

    final leftStartY = _topY(r);
    final rightEndY = _topY(w - r);

    final path = Path()..moveTo(r, leftStartY);

    // Garis atas dengan gelombang lengkung halus mengikuti hillCenterX
    final bumpStart = (hillCenterX - _hillHalfWidth).clamp(r, w - r);
    final bumpEnd = (hillCenterX + _hillHalfWidth).clamp(r, w - r);

    if (bumpStart > r) {
      path.lineTo(bumpStart, _topY(bumpStart));
    }

    const steps = 44;
    if (bumpEnd > bumpStart) {
      for (var i = 1; i <= steps; i++) {
        final x = bumpStart + (bumpEnd - bumpStart) * (i / steps);
        path.lineTo(x, _topY(x));
      }
    }

    if (bumpEnd < w - r) {
      path.lineTo(w - r, rightEndY);
    }

    // Sudut kanan atas -> kanan bawah -> kiri bawah -> kiri atas
    path
      ..quadraticBezierTo(w, rightEndY, w, rightEndY + r)
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r)
      ..lineTo(0, leftStartY + r)
      ..quadraticBezierTo(0, leftStartY, r, leftStartY)
      ..close();

    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildDockPath(size);

    // Bayangan lembut seragam di bawah dock
    final dropShadowPaint = Paint()
      ..color = shadowColor
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    canvas.save();
    canvas.translate(0, 4);
    canvas.drawPath(path, dropShadowPaint);
    canvas.restore();

    // Latar dock gradasi sesuai warna tema aktif
    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [topColor, bottomColor],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(path, bgPaint);

    // Cincin bias lembut tepat konsentris mengikuti bulatan yang meluncur
    canvas.save();
    canvas.clipPath(path);
    final orbCenter = Offset(hillCenterX, orbCenterY);
    final auraPaint = Paint()
      ..shader = RadialGradient(
        colors: [orbAuraColor, orbAuraColor.withValues(alpha: 0.0)],
        stops: const [0.45, 1.0],
      ).createShader(Rect.fromCircle(center: orbCenter, radius: 34));
    canvas.drawCircle(orbCenter, 34, auraPaint);
    canvas.restore();

    // Garis kilau halus mengikuti siluet gelombang
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = rimColor;
    canvas.drawPath(path, rimPaint);
  }

  @override
  bool shouldRepaint(covariant _SlidingCurvedDockPainter oldDelegate) {
    return (oldDelegate.hillCenterX - hillCenterX).abs() > 0.05 ||
        oldDelegate.topColor != topColor ||
        oldDelegate.bottomColor != bottomColor ||
        oldDelegate.rimColor != rimColor ||
        oldDelegate.shadowColor != shadowColor ||
        oldDelegate.orbAuraColor != orbAuraColor;
  }
}

class _SlidingNavSlot extends StatefulWidget {
  const _SlidingNavSlot({
    required this.item,
    required this.isSelected,
    required this.orbTop,
    required this.orbSize,
    required this.activeIconColor,
    required this.activeLabelColor,
    required this.inactiveColor,
    required this.onTap,
  });

  final _NavItemMeta item;
  final bool isSelected;
  final double orbTop;
  final double orbSize;
  final Color activeIconColor;
  final Color activeLabelColor;
  final Color inactiveColor;
  final VoidCallback onTap;

  @override
  State<_SlidingNavSlot> createState() => _SlidingNavSlotState();
}

class _SlidingNavSlotState extends State<_SlidingNavSlot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bounceController;
  late final Animation<double> _bounceScale;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    _bounceScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 0.84)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 24,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.84, end: 1.18)
            .chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 42,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.18, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 34,
      ),
    ]).animate(_bounceController);
  }

  @override
  void didUpdateWidget(covariant _SlidingNavSlot oldWidget) {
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
    final isSelected = widget.isSelected;
    final isCatat = widget.item.isPrimaryAction;

    final iconColor = isSelected
        ? widget.activeIconColor
        : (isCatat ? widget.activeLabelColor : widget.inactiveColor);
    final labelColor = isSelected
        ? widget.activeLabelColor
        : (isCatat ? widget.activeLabelColor : widget.inactiveColor);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) => setState(() => _isPressed = false),
      onTapCancel: () => setState(() => _isPressed = false),
      onTap: () {
        _bounceController.forward(from: 0);
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _isPressed ? 0.90 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Ikon naik presis ke pusat bulatan (top: orbTop, height: orbSize) saat aktif
            AnimatedPositioned(
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutCubic,
              top: isSelected ? widget.orbTop : 27,
              left: 0,
              right: 0,
              height: isSelected ? widget.orbSize : 30,
              child: Center(
                child: ScaleTransition(
                  scale: _bounceScale,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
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
                      isSelected ? widget.item.activeIcon : widget.item.icon,
                      key: ValueKey('${widget.item.label}_$isSelected'),
                      size: isSelected ? 25 : (isCatat ? 24 : 22),
                      color: iconColor,
                    ),
                  ),
                ),
              ),
            ),
            // Label sejajar rapi di bagian bawah dock
            Positioned(
              left: 2,
              right: 2,
              bottom: 10,
              child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 220),
                style: TextStyle(
                  fontSize: isCatat ? 10 : 10.5,
                  fontWeight: isSelected || isCatat
                      ? FontWeight.w800
                      : FontWeight.w600,
                  letterSpacing: isCatat ? 0.4 : 0.0,
                  color: labelColor,
                ),
                child: Text(
                  widget.item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
