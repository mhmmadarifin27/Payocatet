import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_theme_palette.dart';
import '../widgets/payocatet_brand.dart';

/// Gerbang pembuka aplikasi yang menampilkan [SplashScreen] animasi maskot
/// sekali saat aplikasi dibuka, lalu bertransisi mulus ke [child]
/// (halaman Login [AuthScreen] atau Dashboard [MainNavigation]).
class SplashGate extends StatefulWidget {
  const SplashGate({
    super.key,
    required this.child,
    this.enabled = true,
    this.splashDuration = const Duration(milliseconds: 2700),
    this.onSplashStart,
  });

  final Widget child;
  final bool enabled;
  final Duration splashDuration;
  final VoidCallback? onSplashStart;

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  late bool _splashFinished = !widget.enabled;

  @override
  void initState() {
    super.initState();
    if (!_splashFinished && widget.onSplashStart != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onSplashStart?.call();
      });
    }
  }

  void _handleSplashFinished() {
    if (!mounted || _splashFinished) return;
    setState(() => _splashFinished = true);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 420),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        final scale = Tween<double>(begin: 0.97, end: 1.0).animate(
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
        );
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: scale,
            child: child,
          ),
        );
      },
      child: _splashFinished
          ? KeyedSubtree(
              key: const ValueKey('payocatet_app_body'),
              child: widget.child,
            )
          : SplashScreen(
              key: const ValueKey('payocatet_splash_screen'),
              duration: widget.splashDuration,
              onFinished: _handleSplashFinished,
            ),
    );
  }
}

/// Layar pembuka beranimasi dengan maskot resmi PayoCatet
/// ("Burung Sriwijaya Bertanjak").
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.onFinished,
    this.duration = const Duration(milliseconds: 2700),
  });

  static const String waveMascotAsset = 'assets/images/mascot_wave.png';
  static const String heroMascotAsset = 'assets/images/mascot_hero.png';

  final VoidCallback onFinished;
  final Duration duration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _didComplete = false;
  bool _didPrecache = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    )
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _complete();
        }
      })
      ..forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didPrecache) {
      _didPrecache = true;
      precacheImage(const AssetImage(SplashScreen.waveMascotAsset), context);
      precacheImage(const AssetImage(SplashScreen.heroMascotAsset), context);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _complete() {
    if (_didComplete || !mounted) return;
    _didComplete = true;
    widget.onFinished();
  }

  void _handleSkipTap() {
    if (_didComplete || _controller.value < 0.25) return;
    _controller.stop();
    _complete();
  }

  double _curved(
    double t,
    double begin,
    double end, [
    Curve curve = Curves.easeOutCubic,
  ]) {
    if (t <= begin) return 0.0;
    if (t >= end) return 1.0;
    final raw = ((t - begin) / (end - begin)).clamp(0.0, 1.0);
    return curve.transform(raw);
  }

  _MascotMotion _computeMascotMotion(double t) {
    final opacity = _curved(t, 0.0, 0.10, Curves.easeOut).clamp(0.0, 1.0);
    final heroMix = _curved(t, 0.50, 0.55, Curves.easeInOut).clamp(0.0, 1.0);

    // Phase 1 (0.00 - 0.24): Spring bounce entrance with squash & stretch
    if (t < 0.24) {
      final u = (t / 0.24).clamp(0.0, 1.0);
      if (u < 0.55) {
        final p = Curves.easeOutCubic.transform(u / 0.55);
        return _MascotMotion(
          translateY: lerpDouble(64.0, -18.0, p)!,
          scaleX: lerpDouble(0.76, 0.94, p)!,
          scaleY: lerpDouble(1.18, 1.08, p)!,
          rotation: lerpDouble(-0.04, 0.02, p)!,
          opacity: opacity,
          heroMix: heroMix,
        );
      } else if (u < 0.80) {
        final p = Curves.easeInQuad.transform((u - 0.55) / 0.25);
        return _MascotMotion(
          translateY: lerpDouble(-18.0, 4.0, p)!,
          scaleX: lerpDouble(0.94, 1.11, p)!,
          scaleY: lerpDouble(1.08, 0.89, p)!,
          rotation: lerpDouble(0.02, 0.0, p)!,
          opacity: opacity,
          heroMix: heroMix,
        );
      } else {
        final p = Curves.easeOutCubic.transform((u - 0.80) / 0.20);
        return _MascotMotion(
          translateY: lerpDouble(4.0, 0.0, p)!,
          scaleX: lerpDouble(1.11, 1.0, p)!,
          scaleY: lerpDouble(0.89, 1.0, p)!,
          rotation: 0.0,
          opacity: opacity,
          heroMix: heroMix,
        );
      }
    }

    // Phase 2 (0.24 - 0.45): Playful greeting wave rock & breathing bounce
    if (t < 0.45) {
      final u = ((t - 0.24) / 0.21).clamp(0.0, 1.0);
      final envelope = math.sin(u * math.pi);
      final wave = math.sin(u * math.pi * 2.0);
      return _MascotMotion(
        translateY: -wave.abs() * 5.0 * envelope,
        scaleX: 1.0 + wave * 0.015 * envelope,
        scaleY: 1.0 - wave * 0.015 * envelope,
        rotation: wave * 0.055 * envelope,
        opacity: opacity,
        heroMix: heroMix,
      );
    }

    // Phase 3 (0.45 - 0.63): Anticipation crouch -> joyful mini-hop -> pose switch -> cushioned land
    if (t < 0.63) {
      final u = ((t - 0.45) / 0.18).clamp(0.0, 1.0);
      if (u < 0.22) {
        final p = Curves.easeInOut.transform(u / 0.22);
        return _MascotMotion(
          translateY: lerpDouble(0.0, 6.0, p)!,
          scaleX: lerpDouble(1.0, 1.09, p)!,
          scaleY: lerpDouble(1.0, 0.91, p)!,
          rotation: lerpDouble(0.0, 0.02, p)!,
          opacity: opacity,
          heroMix: heroMix,
        );
      } else if (u < 0.68) {
        final p = ((u - 0.22) / 0.46).clamp(0.0, 1.0);
        final arc = math.sin(p * math.pi);
        return _MascotMotion(
          translateY: -26.0 * arc,
          scaleX: 1.0 - 0.07 * arc,
          scaleY: 1.0 + 0.08 * arc,
          rotation: -0.045 * arc,
          opacity: opacity,
          heroMix: heroMix,
        );
      } else {
        final p = ((u - 0.68) / 0.32).clamp(0.0, 1.0);
        final squash = math.sin(p * math.pi);
        return _MascotMotion(
          translateY: 4.0 * squash,
          scaleX: 1.0 + 0.09 * squash,
          scaleY: 1.0 - 0.09 * squash,
          rotation: 0.0,
          opacity: opacity,
          heroMix: heroMix,
        );
      }
    }

    // Phase 4 (0.63 - 1.00): Proud hero idle float with clipboard & pencil
    final u = ((t - 0.63) / 0.37).clamp(0.0, 1.0);
    final bob = math.sin(u * math.pi * 2.0);
    final exitLift = _curved(t, 0.90, 1.0, Curves.easeInCubic);
    return _MascotMotion(
      translateY: -bob * 4.5 - exitLift * 10.0,
      scaleX: 1.0 + exitLift * 0.03,
      scaleY: 1.0 + exitLift * 0.03,
      rotation: bob * 0.022,
      opacity: opacity,
      heroMix: heroMix,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _handleSkipTap,
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isDark
                  ? const [
                      Color(0xFF1A1A20),
                      AppColors.darkBackground,
                      Color(0xFF181611),
                    ]
                  : const [
                      Color(0xFFFFFDF7),
                      AppColors.warmBackground,
                      Color(0xFFFEF6DA),
                    ],
            ),
          ),
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final availH = constraints.maxHeight;
                final isCompact = availH < 640;
                final mascotSize = (availH * 0.34).clamp(150.0, 224.0);
                final stageSize = mascotSize * 1.38;

                return AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    final t = _controller.value;
                    final motion = _computeMascotMotion(t);

                    final badgePop = _curved(t, 0.18, 0.33, Curves.easeOutBack);
                    final badgeOpacity =
                        _curved(t, 0.18, 0.28, Curves.easeOut).clamp(0.0, 1.0);
                    final isHeroCaption = t >= 0.52;

                    final wordmarkSlide =
                        _curved(t, 0.16, 0.34, Curves.easeOutCubic);
                    final wordmarkOpacity =
                        wordmarkSlide.clamp(0.0, 1.0);

                    final taglineSlide =
                        _curved(t, 0.24, 0.42, Curves.easeOutCubic);
                    final taglineOpacity =
                        taglineSlide.clamp(0.0, 1.0);

                    final progress =
                        _curved(t, 0.10, 0.94, Curves.easeInOutCubic)
                            .clamp(0.0, 1.0);
                    final footerOpacity =
                        _curved(t, 0.14, 0.30, Curves.easeOut).clamp(0.0, 1.0);

                    final heightFactor =
                        ((-motion.translateY).clamp(0.0, 32.0)) / 32.0;
                    final shadowScale =
                        (1.0 - heightFactor * 0.32) *
                        _curved(t, 0.04, 0.20, Curves.easeOutCubic)
                            .clamp(0.0, 1.0);
                    final shadowOpacity =
                        ((isDark ? 0.44 : 0.17) *
                                (1.0 - heightFactor * 0.45) *
                                motion.opacity)
                            .clamp(0.0, 1.0);

                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        children: [
                          const Spacer(flex: 2),
                          // Gelembung sapaan singkat di atas maskot
                          Opacity(
                            opacity: badgeOpacity,
                            child: Transform.scale(
                              scale: badgePop.clamp(0.0, 1.15),
                              child: _MascotSpeechPill(
                                isHeroCaption: isHeroCaption,
                                isDark: isDark,
                              ),
                            ),
                          ),
                          SizedBox(height: isCompact ? 4 : 8),
                          // Panggung maskot: aura songket + koin melayang + maskot + bayangan lantai
                          SizedBox(
                            width: stageSize,
                            height: mascotSize + 24,
                            child: Stack(
                              alignment: Alignment.center,
                              clipBehavior: Clip.none,
                              children: [
                                Positioned.fill(
                                  child: CustomPaint(
                                    painter: _SplashAuraAndParticlesPainter(
                                      progress: t,
                                      isDark: isDark,
                                    ),
                                  ),
                                ),
                                // Bayangan lantai dinamis yang mengecil saat maskot melompat
                                Positioned(
                                  bottom: 6,
                                  child: Opacity(
                                    opacity: shadowOpacity,
                                    child: Transform.scale(
                                      scaleX: shadowScale,
                                      scaleY: shadowScale,
                                      child: Container(
                                        width: mascotSize * 0.62,
                                        height: 16,
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          gradient: RadialGradient(
                                            colors: [
                                              (isDark
                                                      ? Colors.black
                                                      : AppColors.charcoalDark)
                                                  .withValues(alpha: 0.72),
                                              Colors.transparent,
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                // Maskot Burung Sriwijaya Bertanjak dengan animasi squash-stretch & transisi pose
                                Positioned(
                                  bottom: 12,
                                  child: Opacity(
                                    opacity: motion.opacity,
                                    child: Transform.translate(
                                      offset: Offset(0, motion.translateY),
                                      child: Transform.rotate(
                                        angle: motion.rotation,
                                        alignment: Alignment.bottomCenter,
                                        child: Transform(
                                          alignment: Alignment.bottomCenter,
                                          transform: Matrix4.diagonal3Values(
                                            motion.scaleX,
                                            motion.scaleY,
                                            1.0,
                                          ),
                                          child: SizedBox(
                                            width: mascotSize,
                                            height: mascotSize,
                                            child: Stack(
                                              fit: StackFit.expand,
                                              children: [
                                                if (motion.heroMix < 1.0)
                                                  Opacity(
                                                    opacity: (1.0 -
                                                            motion.heroMix)
                                                        .clamp(0.0, 1.0),
                                                    child: _MascotSprite(
                                                      assetPath: SplashScreen
                                                          .waveMascotAsset,
                                                      size: mascotSize,
                                                    ),
                                                  ),
                                                if (motion.heroMix > 0.0)
                                                  Opacity(
                                                    opacity: motion.heroMix
                                                        .clamp(0.0, 1.0),
                                                    child: _MascotSprite(
                                                      assetPath: SplashScreen
                                                          .heroMascotAsset,
                                                      size: mascotSize,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: isCompact ? 10 : 18),
                          // Wordmark PayoCatet
                          Opacity(
                            opacity: wordmarkOpacity,
                            child: Transform.translate(
                              offset: Offset(0, (1.0 - wordmarkSlide) * 18.0),
                              child: PayoCatetWordmark(
                                fontSize: isCompact ? 32 : 36,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          // Tagline
                          Opacity(
                            opacity: taglineOpacity,
                            child: Transform.translate(
                              offset: Offset(0, (1.0 - taglineSlide) * 14.0),
                              child: Text(
                                'Catat pengeluaran harian dalam 10 detik',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                          const Spacer(flex: 2),
                          // Indikator progres tipis bergaya PayoCatet
                          Opacity(
                            opacity: footerOpacity,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 152,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? Colors.white.withValues(alpha: 0.12)
                                        : AppColors.charcoalDark
                                            .withValues(alpha: 0.10),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: FractionallySizedBox(
                                      widthFactor: progress,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          gradient: const LinearGradient(
                                            colors: [
                                              AppColors.goldenYellowDeep,
                                              AppColors.goldenYellow,
                                              Color(0xFFFDE047),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  isHeroCaption
                                      ? 'Siap mencatat!'
                                      : 'Menyiapkan catatanmu...',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant
                                        .withValues(alpha: 0.85),
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: isCompact ? 16 : 26),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _MascotMotion {
  const _MascotMotion({
    required this.translateY,
    required this.scaleX,
    required this.scaleY,
    required this.rotation,
    required this.opacity,
    required this.heroMix,
  });

  final double translateY;
  final double scaleX;
  final double scaleY;
  final double rotation;
  final double opacity;
  final double heroMix;
}

class _MascotSprite extends StatelessWidget {
  const _MascotSprite({
    required this.assetPath,
    required this.size,
  });

  final String assetPath;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => Center(
        child: PayoCatetLogo(
          size: size * 0.56,
          borderRadius: 28,
        ),
      ),
    );
  }
}

class _MascotSpeechPill extends StatelessWidget {
  const _MascotSpeechPill({
    required this.isHeroCaption,
    required this.isDark,
  });

  final bool isHeroCaption;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final accent = context.accent;
    final bgColor = isDark ? AppColors.charcoalCard : accent.primary;
    final fgColor = isDark ? Colors.white : accent.onPrimary;
    final iconColor = isDark ? accent.darkAccent : accent.onPrimary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: accent.primary.withValues(alpha: isDark ? 0.26 : 0.22),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isHeroCaption
                ? Icons.edit_note_rounded
                : Icons.auto_awesome_rounded,
            size: 16,
            color: iconColor,
          ),
          const SizedBox(width: 6),
          Text(
            isHeroCaption ? 'Siap catat hari ini!' : 'Halo! Payo Catet!',
            style: TextStyle(
              color: fgColor,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}

class _SplashAuraAndParticlesPainter extends CustomPainter {
  const _SplashAuraAndParticlesPainter({
    required this.progress,
    required this.isDark,
  });

  final double progress;
  final bool isDark;

  double _interval(double begin, double end, [Curve curve = Curves.easeOutCubic]) {
    if (progress <= begin) return 0.0;
    if (progress >= end) return 1.0;
    final raw = ((progress - begin) / (end - begin)).clamp(0.0, 1.0);
    return curve.transform(raw);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.50);
    final baseRadius = math.min(size.width, size.height) * 0.44;
    final auraGrow = _interval(0.0, 0.26, Curves.easeOutBack);
    final breathe = 1.0 + math.sin(progress * math.pi * 4.0) * 0.03;

    // 1. Soft radial golden glow behind mascot
    final glowRadius = (baseRadius * 1.12 * auraGrow * breathe).clamp(1.0, 400.0);
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: isDark
            ? [
                AppColors.goldenYellow.withValues(alpha: 0.26),
                AppColors.goldenYellow.withValues(alpha: 0.07),
                Colors.transparent,
              ]
            : [
                const Color(0xFFFDE047).withValues(alpha: 0.42),
                AppColors.softCream.withValues(alpha: 0.50),
                Colors.transparent,
              ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: glowRadius));
    canvas.drawCircle(center, glowRadius, glowPaint);

    // 2. Subtle rotating golden Palembang songket-inspired diamond ring
    if (auraGrow > 0.05) {
      final ringRadius = baseRadius * 0.86 * auraGrow.clamp(0.0, 1.08);
      final ringOpacity = (auraGrow.clamp(0.0, 1.0) * (isDark ? 0.24 : 0.34));
      final ringPaint = Paint()
        ..color = AppColors.goldenYellow.withValues(alpha: ringOpacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6;
      canvas.drawCircle(center, ringRadius, ringPaint);

      final diamondPaint = Paint()
        ..color = AppColors.goldenYellowDeep.withValues(alpha: ringOpacity * 1.25)
        ..style = PaintingStyle.fill;
      const diamondCount = 12;
      final rotOffset = progress * math.pi * 0.45;
      for (var i = 0; i < diamondCount; i++) {
        final angle = rotOffset + (i * 2 * math.pi / diamondCount);
        final pos = Offset(
          center.dx + math.cos(angle) * ringRadius,
          center.dy + math.sin(angle) * ringRadius,
        );
        _drawDiamond(canvas, pos, i.isEven ? 4.2 : 2.6, angle, diamondPaint);
      }
    }

    // 3. Celebratory ripple ring when mascot switches into Hero clipboard pose (t = 0.50 -> 0.74)
    final rippleT = _interval(0.50, 0.74, Curves.easeOutCubic);
    if (rippleT > 0.0 && rippleT < 1.0) {
      final r = lerpDouble(baseRadius * 0.42, baseRadius * 1.28, rippleT)!;
      final alpha = ((1.0 - rippleT) * (isDark ? 0.45 : 0.55)).clamp(0.0, 1.0);
      final ripplePaint = Paint()
        ..color = AppColors.goldenYellow.withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = lerpDouble(4.0, 1.0, rippleT)!;
      canvas.drawCircle(center, r, ripplePaint);
    }

    // 4. Floating golden coins bursting out and bobbing playfully
    final coinBurst = _interval(0.10, 0.34, Curves.easeOutBack);
    final coinAlpha = _interval(0.10, 0.22, Curves.easeOut).clamp(0.0, 1.0);
    if (coinAlpha > 0.01) {
      final coins = <_CoinSpec>[
        const _CoinSpec(angleDeg: -148, dist: 0.96, radius: 11.5, phase: 0.0),
        const _CoinSpec(angleDeg: -34, dist: 1.00, radius: 10.5, phase: 1.6),
        const _CoinSpec(angleDeg: 158, dist: 0.92, radius: 9.0, phase: 3.1),
        const _CoinSpec(angleDeg: 22, dist: 0.96, radius: 10.0, phase: 4.5),
      ];
      for (final coin in coins) {
        final rad = coin.angleDeg * math.pi / 180.0;
        final bobY = math.sin(progress * math.pi * 4.0 + coin.phase) * 6.0;
        final hopBoost = _interval(0.50, 0.62, Curves.easeOut) *
            (1.0 - _interval(0.62, 0.76, Curves.easeIn)) *
            8.0;
        final d = baseRadius * coin.dist * coinBurst + hopBoost;
        final pos = Offset(
          center.dx + math.cos(rad) * d,
          center.dy + math.sin(rad) * d + bobY,
        );
        final tilt = math.sin(progress * math.pi * 3.0 + coin.phase) * 0.22;
        _drawCoin(canvas, pos, coin.radius, tilt, coinAlpha);
      }
    }

    // 5. Twinkling 4-point golden sparkles around the mascot
    final sparkles = <_SparkleSpec>[
      const _SparkleSpec(angleDeg: -115, dist: 0.96, size: 8.5, phase: 0.2),
      const _SparkleSpec(angleDeg: -65, dist: 0.94, size: 7.5, phase: 1.4),
      const _SparkleSpec(angleDeg: -172, dist: 0.88, size: 6.5, phase: 2.3),
      const _SparkleSpec(angleDeg: -8, dist: 1.04, size: 9.0, phase: 0.9),
      const _SparkleSpec(angleDeg: 135, dist: 0.98, size: 7.0, phase: 3.4),
      const _SparkleSpec(angleDeg: 46, dist: 0.90, size: 6.5, phase: 4.2),
    ];
    final sparkleAppear = _interval(0.14, 0.30, Curves.easeOut).clamp(0.0, 1.0);
    if (sparkleAppear > 0.01) {
      for (final sp in sparkles) {
        final rad = sp.angleDeg * math.pi / 180.0;
        final twinkle =
            0.45 + 0.55 * (0.5 + 0.5 * math.sin(progress * math.pi * 6.0 + sp.phase));
        final popBoost =
            1.0 + math.sin(_interval(0.50, 0.68, Curves.easeOut) * math.pi) * 0.35;
        final pos = Offset(
          center.dx + math.cos(rad) * baseRadius * sp.dist,
          center.dy + math.sin(rad) * baseRadius * sp.dist,
        );
        _drawSparkle(
          canvas,
          pos,
          sp.size * twinkle * popBoost,
          (sparkleAppear * twinkle).clamp(0.0, 1.0),
        );
      }
    }
  }

  void _drawDiamond(
    Canvas canvas,
    Offset center,
    double radius,
    double rotation,
    Paint paint,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);
    final path = Path()
      ..moveTo(0, -radius)
      ..lineTo(radius * 0.65, 0)
      ..lineTo(0, radius)
      ..lineTo(-radius * 0.65, 0)
      ..close();
    canvas.drawPath(path, paint);
    canvas.restore();
  }

  void _drawCoin(
    Canvas canvas,
    Offset center,
    double radius,
    double tilt,
    double alpha,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(tilt);

    final rimPaint = Paint()
      ..color = const Color(0xFFF59E0B).withValues(alpha: alpha)
      ..style = PaintingStyle.fill;
    final facePaint = Paint()
      ..color = const Color(0xFFFACC15).withValues(alpha: alpha)
      ..style = PaintingStyle.fill;
    final innerRingPaint = Paint()
      ..color = const Color(0xFFFEF08A).withValues(alpha: alpha * 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final outlinePaint = Paint()
      ..color = AppColors.charcoalDark.withValues(alpha: alpha * 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    // Slight coin edge thickness
    canvas.drawCircle(const Offset(1.5, 1.5), radius, rimPaint);
    canvas.drawCircle(Offset.zero, radius, facePaint);
    canvas.drawCircle(Offset.zero, radius * 0.68, innerRingPaint);
    canvas.drawCircle(Offset.zero, radius, outlinePaint);

    // Subtle specular glint
    final glintPaint = Paint()
      ..color = Colors.white.withValues(alpha: alpha * 0.85)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(-radius * 0.35, -radius * 0.25),
      Offset(-radius * 0.08, -radius * 0.45),
      glintPaint,
    );

    canvas.restore();
  }

  void _drawSparkle(Canvas canvas, Offset center, double size, double alpha) {
    final path = Path()
      ..moveTo(center.dx, center.dy - size)
      ..quadraticBezierTo(center.dx, center.dy, center.dx + size, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy + size)
      ..quadraticBezierTo(center.dx, center.dy, center.dx - size, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy - size)
      ..close();

    final fillPaint = Paint()
      ..color = AppColors.goldenYellow.withValues(alpha: alpha)
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, fillPaint);

    final corePaint = Paint()
      ..color = Colors.white.withValues(alpha: alpha * 0.85)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, size * 0.22, corePaint);
  }

  @override
  bool shouldRepaint(covariant _SplashAuraAndParticlesPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.isDark != isDark;
  }
}

class _CoinSpec {
  const _CoinSpec({
    required this.angleDeg,
    required this.dist,
    required this.radius,
    required this.phase,
  });

  final double angleDeg;
  final double dist;
  final double radius;
  final double phase;
}

class _SparkleSpec {
  const _SparkleSpec({
    required this.angleDeg,
    required this.dist,
    required this.size,
    required this.phase,
  });

  final double angleDeg;
  final double dist;
  final double size;
  final double phase;
}
