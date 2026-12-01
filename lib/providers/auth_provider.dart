import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({
    this.isCloudEnabled = true,
  }) {
    if (isCloudEnabled) {
      final auth = Supabase.instance.client.auth;
      _session = auth.currentSession;
      _authSub = auth.onAuthStateChange.listen((data) {
        _session = data.session;
        _isBusy = false;
        notifyListeners();
      });
    }
  }

  final bool isCloudEnabled;
  StreamSubscription<AuthState>? _authSub;
  Session? _session;
  bool _isBusy = false;
  String? _errorMessage;

  Session? get session => _session;
  User? get user => _session?.user;
  bool get isAuthenticated => !isCloudEnabled || _session != null;
  bool get isBusy => _isBusy;
  String? get errorMessage => _errorMessage;

  String get displayName {
    final meta = user?.userMetadata;
    final fromMeta =
        (meta?['full_name'] ?? meta?['name'])?.toString().trim() ?? '';
    if (fromMeta.isNotEmpty) return fromMeta;
    final mail = user?.email ?? '';
    if (mail.contains('@')) return mail.split('@').first;
    return 'Pengguna PayoCatet';
  }

  String get email => user?.email ?? '';

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (!isCloudEnabled) return true;
    _setBusy(true);
    try {
      final response = await Supabase.instance.client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      _session = response.session;
      return _session != null;
    } on AuthException catch (e) {
      _errorMessage = _mapAuthError(e.message);
      return false;
    } catch (e) {
      _errorMessage = _mapGenericError(e);
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<({bool success, bool needsEmailConfirmation})> signUpWithEmail({
    required String fullName,
    required String email,
    required String password,
  }) async {
    if (!isCloudEnabled) {
      return (success: true, needsEmailConfirmation: false);
    }
    _setBusy(true);
    try {
      final response = await Supabase.instance.client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'full_name': fullName.trim()},
      );
      _session = response.session;
      final needsConfirm = response.user != null && response.session == null;
      return (
        success: response.user != null,
        needsEmailConfirmation: needsConfirm,
      );
    } on AuthException catch (e) {
      _errorMessage = _mapAuthError(e.message);
      return (success: false, needsEmailConfirmation: false);
    } catch (e) {
      _errorMessage = _mapGenericError(e);
      return (success: false, needsEmailConfirmation: false);
    } finally {
      _setBusy(false);
    }
  }

  Future<void> signOut() async {
    if (!isCloudEnabled) return;
    _setBusy(true);
    try {
      await Supabase.instance.client.auth.signOut();
      _session = null;
    } finally {
      _setBusy(false);
    }
  }

  void _setBusy(bool value) {
    _isBusy = value;
    if (value) _errorMessage = null;
    notifyListeners();
  }

  String _mapAuthError(String raw) {
    final lower = raw.toLowerCase();
    if (lower.contains('invalid login credentials')) {
      return 'Email atau kata sandi salah. Periksa kembali lalu coba lagi.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Email belum dikonfirmasi. Cek kotak masuk email kamu (atau matikan Confirm Email di Supabase Dashboard).';
    }
    if (lower.contains('user already registered')) {
      return 'Email ini sudah terdaftar. Silakan masuk dengan akun tersebut.';
    }
    if (lower.contains('rate limit')) {
      return 'Terlalu banyak percobaan pengiriman email. Matikan "Confirm email" di Supabase Dashboard atau coba lagi nanti.';
    }
    return raw;
  }

  String _mapGenericError(Object error) {
    final text = error.toString().toLowerCase();
    if (text.contains('socket') || text.contains('host lookup')) {
      return 'Tidak ada koneksi internet. Pastikan HP terhubung ke jaringan.';
    }
    return 'Terjadi kendala saat login: $error';
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
