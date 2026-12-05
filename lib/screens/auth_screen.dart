import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_theme_palette.dart';
import '../providers/auth_provider.dart';
import '../widgets/keyboard_inset_padding.dart';
import '../widgets/payocatet_brand.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  bool _isRegisterMode = false;
  bool _obscurePassword = true;

  String? _nameError;
  String? _emailError;
  String? _passwordError;
  String? _infoMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _setMode(bool registerMode) {
    if (_isRegisterMode == registerMode) return;
    context.read<AuthProvider>().clearError();
    setState(() {
      _isRegisterMode = registerMode;
      _nameError = null;
      _emailError = null;
      _passwordError = null;
      _infoMessage = null;
    });
  }

  bool _validateInputs() {
    String? nameErr;
    String? emailErr;
    String? passErr;

    if (_isRegisterMode && _nameController.text.trim().isEmpty) {
      nameErr = 'Masukkan nama lengkap kamu.';
    }

    final email = _emailController.text.trim();
    if (email.isEmpty) {
      emailErr = 'Masukkan alamat email.';
    } else if (!email.contains('@') || !email.contains('.')) {
      emailErr = 'Format alamat email tidak valid.';
    }

    final password = _passwordController.text;
    if (password.isEmpty) {
      passErr = 'Masukkan kata sandi.';
    } else if (password.length < 6) {
      passErr = 'Kata sandi minimal 6 karakter.';
    }

    setState(() {
      _nameError = nameErr;
      _emailError = emailErr;
      _passwordError = passErr;
    });

    return nameErr == null && emailErr == null && passErr == null;
  }

  Future<void> _submitEmail() async {
    FocusScope.of(context).unfocus();
    if (!_validateInputs()) return;
    setState(() => _infoMessage = null);

    final auth = context.read<AuthProvider>();
    if (_isRegisterMode) {
      final result = await auth.signUpWithEmail(
        fullName: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
      );
      if (result.success && result.needsEmailConfirmation && mounted) {
        setState(() {
          _infoMessage =
              'Akun berhasil dibuat! Cek email untuk konfirmasi sebelum masuk.';
          _isRegisterMode = false;
        });
      }
    } else {
      await auth.signInWithEmail(
        email: _emailController.text,
        password: _passwordController.text,
      );
    }
  }

  Future<void> _openForgotPasswordDialog() async {
    final resetEmailController = TextEditingController(
      text: _emailController.text.trim(),
    );
    String? dialogError;
    bool isSending = false;

    final resultMessage = await showDialog<String>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final theme = Theme.of(ctx);
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              title: const Text(
                'Lupa Kata Sandi?',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Masukkan alamat email akun PayoCatet kamu untuk menerima tautan reset kata sandi.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: resetEmailController,
                    keyboardType: TextInputType.emailAddress,
                    autocorrect: false,
                    decoration: InputDecoration(
                      hintText: 'Alamat email',
                      prefixIcon: const Icon(Icons.mail_rounded, size: 20),
                      errorText: dialogError,
                    ),
                    onChanged: (_) {
                      if (dialogError != null) {
                        setDialogState(() => dialogError = null);
                      }
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed:
                      isSending ? null : () => Navigator.of(dialogCtx).pop(),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: isSending
                      ? null
                      : () async {
                          setDialogState(() {
                            isSending = true;
                            dialogError = null;
                          });
                          final res = await context
                              .read<AuthProvider>()
                              .resetPasswordForEmail(
                                resetEmailController.text,
                              );
                          if (!dialogCtx.mounted) return;
                          if (res.success) {
                            Navigator.of(dialogCtx).pop(res.message);
                          } else {
                            setDialogState(() {
                              isSending = false;
                              dialogError = res.message;
                            });
                          }
                        },
                  child: isSending
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: context.accent.onPrimary,
                          ),
                        )
                      : const Text('Kirim Tautan'),
                ),
              ],
            );
          },
        );
      },
    );

    resetEmailController.dispose();
    if (resultMessage != null && mounted) {
      setState(() => _infoMessage = resultMessage);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;
    final accent = context.accent;
    final auth = context.watch<AuthProvider>();

    final headerFg = isDark ? Colors.white : accent.onPrimary;
    final headerSubFg = headerFg.withValues(alpha: 0.80);
    final sheetBg = isDark ? AppColors.darkSurface : Colors.white;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: sheetBg,
      body: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            physics: const ClampingScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Stack(
                  children: [
                    // Latar header atas bertema (Mode Terang) / gelap elegan (Mode Gelap)
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: 310,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: isDark
                                ? const [
                                    Color(0xFF0C0E14),
                                    Color(0xFF171B26),
                                  ]
                                : [
                                    accent.deep,
                                    accent.primary,
                                  ],
                          ),
                        ),
                        child: CustomPaint(
                          painter: _AuthHeaderGlowPainter(
                            streakColor: isDark
                                ? accent.darkAccent
                                : Colors.white,
                            isDark: isDark,
                          ),
                        ),
                      ),
                    ),

                    // Konten utama: Header + Kartu Putih/Gelap Melengkung
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Bagian Header Atas
                        SafeArea(
                          bottom: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(26, 26, 26, 30),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const PayoCatetLogo(
                                      size: 36,
                                      borderRadius: 10,
                                      showShadow: false,
                                    ),
                                    const SizedBox(width: 10),
                                    Text.rich(
                                      TextSpan(
                                        children: [
                                          TextSpan(
                                            text: 'Payo',
                                            style: TextStyle(
                                              fontSize: 22,
                                              fontWeight: FontWeight.w900,
                                              letterSpacing: -0.4,
                                              color: headerFg,
                                            ),
                                          ),
                                          TextSpan(
                                            text: 'Catet',
                                            style: TextStyle(
                                              fontSize: 22,
                                              fontWeight: FontWeight.w800,
                                              fontStyle: FontStyle.italic,
                                              letterSpacing: -0.3,
                                              color: isDark
                                                  ? accent.darkAccent
                                                  : headerFg.withValues(
                                                      alpha: 0.92,
                                                    ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 22),
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 220),
                                  child: Column(
                                    key: ValueKey(_isRegisterMode),
                                    children: [
                                      Text(
                                        _isRegisterMode
                                            ? 'Mulai catat keuanganmu.'
                                            : 'Selamat datang kembali.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 27,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: -0.6,
                                          height: 1.15,
                                          color: headerFg,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        _isRegisterMode
                                            ? 'Buat akun gratis dan catat pengeluaran dalam 10 detik.'
                                            : 'Lanjutkan catatan keuanganmu — semua tersimpan rapi.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w500,
                                          color: headerSubFg,
                                          height: 1.35,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Kartu Form Melengkung di Bawah
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: sheetBg,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(32),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: isDark ? 0.35 : 0.08,
                                  ),
                                  blurRadius: 20,
                                  offset: const Offset(0, -4),
                                ),
                              ],
                            ),
                            child: SafeArea(
                              top: false,
                              child: Center(
                                child: ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 420),
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      24,
                                      26,
                                      24,
                                      28,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        // Segmented Toggle: Masuk | Daftar
                                        _AuthSegmentedToggle(
                                          isRegisterMode: _isRegisterMode,
                                          onChanged: _setMode,
                                        ),
                                        const SizedBox(height: 22),

                                        // Field Nama Lengkap (khusus Daftar)
                                        AnimatedSize(
                                          duration:
                                              const Duration(milliseconds: 220),
                                          curve: Curves.easeOutCubic,
                                          child: _isRegisterMode
                                              ? Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                    bottom: 14,
                                                  ),
                                                  child: _AuthInputField(
                                                    controller: _nameController,
                                                    focusNode: _nameFocus,
                                                    hintText: 'Nama Lengkap',
                                                    icon: Icons.person_rounded,
                                                    textInputAction:
                                                        TextInputAction.next,
                                                    errorText: _nameError,
                                                    onChanged: (_) {
                                                      if (_nameError != null) {
                                                        setState(
                                                          () =>
                                                              _nameError = null,
                                                        );
                                                      }
                                                    },
                                                    onSubmitted: (_) =>
                                                        _emailFocus
                                                            .requestFocus(),
                                                  ),
                                                )
                                              : const SizedBox.shrink(),
                                        ),

                                        // Field Email
                                        _AuthInputField(
                                          controller: _emailController,
                                          focusNode: _emailFocus,
                                          hintText: 'Alamat email',
                                          icon: Icons.mail_rounded,
                                          keyboardType:
                                              TextInputType.emailAddress,
                                          textInputAction: TextInputAction.next,
                                          errorText: _emailError,
                                          onChanged: (_) {
                                            if (_emailError != null) {
                                              setState(
                                                () => _emailError = null,
                                              );
                                            }
                                          },
                                          onSubmitted: (_) =>
                                              _passwordFocus.requestFocus(),
                                        ),
                                        const SizedBox(height: 14),

                                        // Field Kata Sandi
                                        _AuthInputField(
                                          controller: _passwordController,
                                          focusNode: _passwordFocus,
                                          hintText: 'Kata sandi',
                                          icon: Icons.lock_rounded,
                                          obscureText: _obscurePassword,
                                          textInputAction: TextInputAction.done,
                                          errorText: _passwordError,
                                          onChanged: (_) {
                                            if (_passwordError != null) {
                                              setState(
                                                () => _passwordError = null,
                                              );
                                            }
                                          },
                                          onSubmitted: (_) => _submitEmail(),
                                          suffixIcon: IconButton(
                                            tooltip: _obscurePassword
                                                ? 'Tampilkan sandi'
                                                : 'Sembunyikan sandi',
                                            onPressed: () => setState(
                                              () => _obscurePassword =
                                                  !_obscurePassword,
                                            ),
                                            icon: Icon(
                                              _obscurePassword
                                                  ? Icons
                                                      .visibility_off_rounded
                                                  : Icons.visibility_rounded,
                                              size: 20,
                                              color: colorScheme
                                                  .onSurfaceVariant,
                                            ),
                                          ),
                                        ),

                                        // Tautan Lupa Kata Sandi (Mode Masuk)
                                        if (!_isRegisterMode) ...[
                                          const SizedBox(height: 8),
                                          Align(
                                            alignment: Alignment.centerRight,
                                            child: TextButton(
                                              key: const ValueKey(
                                                'auth_forgot_password',
                                              ),
                                              onPressed: auth.isBusy
                                                  ? null
                                                  : _openForgotPasswordDialog,
                                              style: TextButton.styleFrom(
                                                foregroundColor: accent
                                                    .adaptiveAccent(isDark),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 4,
                                                  vertical: 4,
                                                ),
                                                minimumSize: Size.zero,
                                                tapTargetSize:
                                                    MaterialTapTargetSize
                                                        .shrinkWrap,
                                              ),
                                              child: const Text(
                                                'Lupa Kata Sandi?',
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],

                                        // Banner Error Server
                                        if (auth.errorMessage != null) ...[
                                          const SizedBox(height: 14),
                                          Container(
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(
                                              color: colorScheme.errorContainer
                                                  .withValues(alpha: 0.78),
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                            ),
                                            child: Row(
                                              children: [
                                                Icon(
                                                  Icons.error_outline_rounded,
                                                  size: 18,
                                                  color: colorScheme
                                                      .onErrorContainer,
                                                ),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Text(
                                                    auth.errorMessage!,
                                                    style: theme
                                                        .textTheme.bodySmall
                                                        ?.copyWith(
                                                      color: colorScheme
                                                          .onErrorContainer,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],

                                        // Banner Info (Konfirmasi Email / Reset Sandi)
                                        if (_infoMessage != null) ...[
                                          const SizedBox(height: 14),
                                          Container(
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(
                                              color: isDark
                                                  ? accent.primary
                                                      .withValues(alpha: 0.16)
                                                  : accent.soft,
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              border: Border.all(
                                                color: accent.primary
                                                    .withValues(alpha: 0.45),
                                              ),
                                            ),
                                            child: Row(
                                              children: [
                                                Icon(
                                                  Icons
                                                      .check_circle_outline_rounded,
                                                  size: 18,
                                                  color: accent
                                                      .adaptiveLabel(isDark),
                                                ),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Text(
                                                    _infoMessage!,
                                                    style: theme
                                                        .textTheme.bodySmall
                                                        ?.copyWith(
                                                      color:
                                                          colorScheme.onSurface,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],

                                        const SizedBox(height: 22),

                                        // Tombol CTA Utama Full-Width (warna tema aktif)
                                        SizedBox(
                                          height: 54,
                                          child: FilledButton(
                                            key: const ValueKey(
                                              'auth_submit_button',
                                            ),
                                            onPressed: auth.isBusy
                                                ? null
                                                : _submitEmail,
                                            style: FilledButton.styleFrom(
                                              backgroundColor:
                                                  accent.activePillBg(isDark),
                                              foregroundColor:
                                                  accent.activePillFg(isDark),
                                              elevation: 0,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(16),
                                              ),
                                            ),
                                            child: auth.isBusy
                                                ? SizedBox(
                                                    width: 22,
                                                    height: 22,
                                                    child:
                                                        CircularProgressIndicator(
                                                      strokeWidth: 2.4,
                                                      color: accent
                                                          .activePillFg(isDark),
                                                    ),
                                                  )
                                                : Text(
                                                    _isRegisterMode
                                                        ? 'Buat Akun'
                                                        : 'Masuk Sekarang',
                                                    style: const TextStyle(
                                                      fontSize: 16,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                    ),
                                                  ),
                                          ),
                                        ),

                                        const KeyboardInsetSpacer(),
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

class _AuthSegmentedToggle extends StatelessWidget {
  const _AuthSegmentedToggle({
    required this.isRegisterMode,
    required this.onChanged,
  });

  final bool isRegisterMode;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;
    final accent = context.accent;

    final trackBg =
        isDark ? AppColors.darkBackground : const Color(0xFFF2F3F7);
    final activeBg = accent.activePillBg(isDark);
    final activeFg = accent.activePillFg(isDark);

    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: trackBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final halfWidth = constraints.maxWidth / 2;
          return Stack(
            children: [
              AnimatedAlign(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: isRegisterMode
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                child: Container(
                  width: halfWidth,
                  height: double.infinity,
                  decoration: BoxDecoration(
                    color: activeBg,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: activeBg.withValues(alpha: 0.25),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      key: const ValueKey('auth_tab_login'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onChanged(false),
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 180),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: !isRegisterMode
                                ? activeFg
                                : colorScheme.onSurfaceVariant,
                          ),
                          child: const Text('Masuk'),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      key: const ValueKey('auth_tab_register'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onChanged(true),
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 180),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: isRegisterMode
                                ? activeFg
                                : colorScheme.onSurfaceVariant,
                          ),
                          child: const Text('Daftar'),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _AuthInputField extends StatefulWidget {
  const _AuthInputField({
    required this.controller,
    required this.focusNode,
    required this.hintText,
    required this.icon,
    required this.textInputAction,
    this.keyboardType,
    this.obscureText = false,
    this.errorText,
    this.suffixIcon,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hintText;
  final IconData icon;
  final TextInputAction textInputAction;
  final TextInputType? keyboardType;
  final bool obscureText;
  final String? errorText;
  final Widget? suffixIcon;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<_AuthInputField> createState() => _AuthInputFieldState();
}

class _AuthInputFieldState extends State<_AuthInputField> {
  bool _hasFocus = false;

  @override
  void initState() {
    super.initState();
    _hasFocus = widget.focusNode.hasFocus;
    widget.focusNode.addListener(_handleFocusChange);
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_handleFocusChange);
    super.dispose();
  }

  void _handleFocusChange() {
    if (mounted && _hasFocus != widget.focusNode.hasFocus) {
      setState(() => _hasFocus = widget.focusNode.hasFocus);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorScheme = theme.colorScheme;
    final accent = context.accent;
    final hasError = widget.errorText != null;

    final fillColor = hasError
        ? colorScheme.error.withValues(alpha: isDark ? 0.14 : 0.05)
        : (isDark ? const Color(0xFF1F2029) : const Color(0xFFF5F6FA));
    final borderColor = hasError
        ? colorScheme.error
        : (_hasFocus
            ? accent.activePillBg(isDark)
            : colorScheme.outlineVariant.withValues(alpha: isDark ? 0.32 : 0.7));
    final iconColor = hasError
        ? colorScheme.error
        : (_hasFocus
            ? accent.adaptiveLabel(isDark)
            : colorScheme.onSurfaceVariant);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          decoration: BoxDecoration(
            color: fillColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: borderColor,
              width: hasError || _hasFocus ? 1.5 : 1.0,
            ),
          ),
          child: TextField(
            controller: widget.controller,
            focusNode: widget.focusNode,
            keyboardType: widget.keyboardType,
            obscureText: widget.obscureText,
            autocorrect: false,
            enableSuggestions: false,
            enableIMEPersonalizedLearning: false,
            textInputAction: widget.textInputAction,
            onChanged: widget.onChanged,
            onSubmitted: widget.onSubmitted,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
            decoration: InputDecoration(
              hintText: widget.hintText,
              hintStyle: TextStyle(
                color: hasError
                    ? colorScheme.error.withValues(alpha: 0.72)
                    : colorScheme.onSurfaceVariant.withValues(alpha: 0.75),
                fontWeight: FontWeight.w500,
              ),
              prefixIcon: Icon(widget.icon, size: 20, color: iconColor),
              suffixIcon: widget.suffixIcon,
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 16,
              ),
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Row(
              children: [
                Icon(
                  Icons.error_rounded,
                  size: 14,
                  color: colorScheme.error,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    widget.errorText!,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.error,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Efek kilau garis cahaya halus pada latar header Login (menyesuaikan tema).
class _AuthHeaderGlowPainter extends CustomPainter {
  const _AuthHeaderGlowPainter({
    required this.streakColor,
    required this.isDark,
  });

  final Color streakColor;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    // Radial glow halus di kanan atas
    final glowPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.55, -0.25),
        radius: 0.9,
        colors: [
          streakColor.withValues(alpha: isDark ? 0.16 : 0.20),
          streakColor.withValues(alpha: 0.0),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, glowPaint);

    // Garis cahaya bergaya petir halus di sisi kanan (seperti referensi)
    final path = Path()
      ..moveTo(size.width * 0.72, 0)
      ..lineTo(size.width * 0.67, size.height * 0.28)
      ..lineTo(size.width * 0.75, size.height * 0.56)
      ..lineTo(size.width * 0.69, size.height * 0.92);

    final outerGlow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..color = streakColor.withValues(alpha: isDark ? 0.18 : 0.16)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawPath(path, outerGlow);

    final coreLine = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..color = streakColor.withValues(alpha: isDark ? 0.55 : 0.45);
    canvas.drawPath(path, coreLine);
  }

  @override
  bool shouldRepaint(covariant _AuthHeaderGlowPainter oldDelegate) =>
      oldDelegate.streakColor != streakColor || oldDelegate.isDark != isDark;
}
