class SupabaseConfig {
  SupabaseConfig._();

  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://rntqbsxajdoryuczoegl.supabase.co',
  );

  /// Hanya menggunakan Publishable Key publik yang aman untuk aplikasi mobile
  /// (keamanan data dijaga ketat oleh Row Level Security di PostgreSQL).
  static const String publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_ZbUmIrfiYZiywj3j-f8N_Q_Ctb4_Rxo',
  );

  /// Deep link callback untuk Google OAuth agar kembali otomatis ke PayoCatet.
  static const String oauthRedirectUrl = 'io.payocatet.app://login-callback';
}
