import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/supabase_config.dart';
import 'core/constants/app_colors.dart';
import 'core/constants/app_theme_palette.dart';
import 'providers/auth_provider.dart';
import 'providers/finance_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/theme_provider.dart';
import 'repositories/finance_repository.dart';
import 'repositories/local_finance_repository.dart';
import 'repositories/supabase_finance_repository.dart';
import 'screens/auth_screen.dart';
import 'screens/main_navigation.dart';
import 'screens/splash_screen.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({
    super.key,
    this.repository,
    this.notificationService,
    this.useCloudAuth = true,
    this.showSplash = true,
  });

  final FinanceRepository? repository;
  final AppNotificationService? notificationService;
  final bool useCloudAuth;
  final bool showSplash;

  static final Map<String, ThemeData> _themeCache = {};

  static ThemeData _themeFor(AppThemePalette palette, Brightness brightness) {
    final cacheKey = '${palette.id}_${brightness.name}';
    return _themeCache.putIfAbsent(
      cacheKey,
      () => _buildTheme(palette, brightness),
    );
  }

  static ThemeData _buildTheme(
    AppThemePalette palette,
    Brightness brightness,
  ) {
    final isDark = brightness == Brightness.dark;
    final accent = AppAccentTheme.fromPalette(palette);
    final baseScheme = ColorScheme.fromSeed(
      seedColor: palette.primary,
      brightness: brightness,
    );

    final colorScheme = isDark
        ? baseScheme.copyWith(
            primary: palette.darkAccent,
            onPrimary: AppColors.charcoalDark,
            surface: AppColors.darkBackground,
            surfaceContainerLow: AppColors.darkBackground,
            surfaceContainerLowest: AppColors.darkSurface,
          )
        : baseScheme.copyWith(
            primary: palette.primary,
            onPrimary: palette.onPrimary,
            secondary: palette.deep,
            onSecondary: Colors.white,
            surface: AppColors.warmBackground,
            surfaceContainerLow: AppColors.warmBackground,
            surfaceContainerLowest: Colors.white,
            outlineVariant: AppColors.cardBorderLight,
          );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      extensions: [accent],
      scaffoldBackgroundColor:
          isDark ? AppColors.darkBackground : AppColors.warmBackground,
      appBarTheme: AppBarTheme(
        backgroundColor: palette.primary,
        foregroundColor: palette.onPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: palette.onPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
        iconTheme: IconThemeData(color: palette.onPrimary),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: palette.primary,
          foregroundColor: palette.onPrimary,
          textStyle: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 15,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: isDark ? palette.darkAccent : palette.deep,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: isDark ? Colors.white : palette.deep,
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
        side: BorderSide(color: colorScheme.outlineVariant, width: 1.5),
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return isDark ? palette.darkAccent : palette.primary;
          }
          return Colors.transparent;
        }),
        checkColor: WidgetStateProperty.all(
          isDark ? AppColors.charcoalDark : palette.onPrimary,
        ),
      ),
      chipTheme: ChipThemeData(
        selectedColor: isDark ? palette.darkAccent : palette.primary,
        checkmarkColor: isDark ? AppColors.charcoalDark : palette.onPrimary,
        secondaryLabelStyle: TextStyle(
          color: isDark ? AppColors.charcoalDark : palette.onPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.onPrimary;
          }
          return Colors.white;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.primary;
          }
          return isDark
              ? Colors.white.withValues(alpha: 0.2)
              : const Color(0xFFD4D4D8);
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? AppColors.darkSurface : Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: isDark ? palette.darkAccent : palette.primary,
            width: 1.8,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final effectiveRepository = repository ??
        (useCloudAuth
            ? SupabaseFinanceRepository()
            : LocalFinanceRepository());

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(
          create: (_) => AuthProvider(isCloudEnabled: useCloudAuth),
        ),
        ChangeNotifierProvider(
          create: (_) => FinanceProvider(repository: effectiveRepository),
        ),
        ChangeNotifierProxyProvider<FinanceProvider, NotificationProvider>(
          create: (_) => NotificationProvider(service: notificationService),
          update: (_, finance, notifications) {
            final provider = notifications ??
                NotificationProvider(service: notificationService);
            provider.syncFinanceData(
              hasInitialized: !finance.isLoading &&
                  finance.allCategories.isNotEmpty,
              todayTransactions: finance.todayTransactions,
              monthTransactions: finance.monthTransactions,
              recurringItems: finance.recurringTransactions,
              categories: finance.allCategories,
              savingsGoals: finance.savingsGoals,
            );
            return provider;
          },
        ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          final palette = themeProvider.palette;
          return MaterialApp(
            title: 'PayoCatet',
            debugShowCheckedModeBanner: false,
            theme: _themeFor(palette, Brightness.light),
            darkTheme: _themeFor(palette, Brightness.dark),
            themeMode: themeProvider.themeMode,
            home: Selector<AuthProvider, ({bool isAuth, String? userId})>(
              selector: (_, auth) => (
                isAuth: auth.isAuthenticated,
                userId: auth.user?.id,
              ),
              builder: (context, authState, _) {
                return SplashGate(
                  enabled: showSplash,
                  onSplashStart: () {
                    if (authState.isAuth) {
                      context.read<FinanceProvider>().ensureInitialized();
                    }
                  },
                  child: authState.isAuth
                      ? MainNavigation(
                          key: ValueKey(authState.userId ?? 'local'),
                        )
                      : const AuthScreen(),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
