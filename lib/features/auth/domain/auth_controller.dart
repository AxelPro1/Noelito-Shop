import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../data/supabase_auth_service.dart';

class AuthController extends ChangeNotifier {
  SupabaseAuthService? _authService;
  StreamSubscription<AuthState>? _authSubscription;

  User? _user;
  CustomerProfile? _profile;
  bool _isLoading = false;
  String? _errorMessage;
  String? _infoMessage;
  bool _isDisposed = false;

  User? get user => _user;
  CustomerProfile? get profile => _profile;
  bool get isAuthenticated => _user != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get infoMessage => _infoMessage;

  void initialize() {
    if (!SupabaseConfig.isConfigured) {
      debugPrint(
        '[NOELITO AUTH] SupabaseConfig no configurado. Auth desactivado.',
      );
      return;
    }

    final service = SupabaseAuthService(Supabase.instance.client);
    _authService = service;
    _user = service.currentUser;

    if (_user != null) {
      unawaited(_loadProfile());
    }

    _authSubscription?.cancel();
    _authSubscription = service.authStateChanges.listen((authState) {
      _user = authState.session?.user;
      if (_user != null) {
        unawaited(_loadProfile());
      } else {
        _profile = null;
      }
      _safeNotify();
    });

    _safeNotify();
  }

  Future<void> _loadProfile() async {
    final service = _authService;
    if (service == null || _isDisposed) return;

    try {
      _profile = await service.fetchCurrentProfile();
    } catch (error) {
      debugPrint('[NOELITO AUTH] Error cargando perfil: $error');
    } finally {
      _safeNotify();
    }
  }

  Future<bool> signInWithGoogle({required bool isRegisterMode}) async {
    final service = _authService;
    if (service == null) {
      _errorMessage = 'Supabase no está configurado en supabase_config.dart.';
      _safeNotify();
      return false;
    }

    _setBusy(true);
    try {
      await service.signInWithGoogle(isRegisterMode: isRegisterMode);
      await _loadProfile();
      return true;
    } on AuthException catch (e) {
      _errorMessage = _humanizeAuthError(e.message);
      return false;
    } catch (e) {
      _errorMessage = _humanizeAuthError(e.toString());
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<bool> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final service = _authService;
    if (service == null) {
      _errorMessage = 'Supabase no está configurado en supabase_config.dart.';
      _safeNotify();
      return false;
    }

    _setBusy(true);
    try {
      await service.signInWithEmail(email: email, password: password);
      await _loadProfile();
      return true;
    } on AuthException catch (e) {
      _errorMessage = _humanizeAuthError(e.message);
      return false;
    } catch (e) {
      _errorMessage = _humanizeAuthError(e.toString());
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<bool> signUpWithEmail({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final service = _authService;
    if (service == null) {
      _errorMessage = 'Supabase no está configurado en supabase_config.dart.';
      _safeNotify();
      return false;
    }

    _setBusy(true);
    try {
      final response = await service.signUpWithEmail(
        fullName: fullName,
        email: email,
        password: password,
      );

      if (response.session != null) {
        await _loadProfile();
        return true;
      }

      _infoMessage = 'Cuenta creada. Revisa tu correo para confirmarla y luego inicia sesión.';
      return false;
    } on AuthException catch (e) {
      _errorMessage = _humanizeAuthError(e.message);
      return false;
    } catch (e) {
      _errorMessage = _humanizeAuthError(e.toString());
      return false;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> signOut() async {
    final service = _authService;
    if (service == null) return;

    _setBusy(true);
    try {
      await service.signOut();
      _user = null;
      _profile = null;
    } finally {
      _setBusy(false);
    }
  }

  void clearMessages() {
    _errorMessage = null;
    _infoMessage = null;
    _safeNotify();
  }

  void _setBusy(bool value) {
    _isLoading = value;
    if (value) {
      _errorMessage = null;
      _infoMessage = null;
    }
    _safeNotify();
  }

  String _humanizeAuthError(String raw) {
    final lower = raw.toLowerCase();
    if (lower.contains('invalid login credentials')) {
      return 'Correo o contraseña incorrectos.';
    }
    if (lower.contains('user already registered')) {
      return 'Este correo ya tiene una cuenta registrada. Inicia sesión.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Debes confirmar tu correo electrónico antes de ingresar.';
    }
    if (lower.contains('apiexception: 10')) {
      return 'Error de firma Android (ApiException: 10). Falta registrar el SHA-1 o usar el Web Client ID en googleWebClientId.';
    }
    return raw;
  }

  void _safeNotify() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _authSubscription?.cancel();
    super.dispose();
  }
}
