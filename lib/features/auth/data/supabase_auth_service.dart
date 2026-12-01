import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';

final class CustomerProfile {
  final String id;
  final String email;
  final String fullName;
  final String? avatarUrl;
  final String role;

  const CustomerProfile({
    required this.id,
    required this.email,
    required this.fullName,
    required this.avatarUrl,
    required this.role,
  });

  bool get isAdmin => role == 'admin';

  factory CustomerProfile.fromMap(Map<String, dynamic> map) {
    return CustomerProfile(
      id: (map['id'] ?? '').toString(),
      email: (map['email'] ?? '').toString(),
      fullName: (map['full_name'] ?? '').toString(),
      avatarUrl: map['avatar_url']?.toString(),
      role: (map['role'] ?? 'customer').toString(),
    );
  }
}

class SupabaseAuthService {
  final SupabaseClient _supabase;

  const SupabaseAuthService(this._supabase);

  User? get currentUser => _supabase.auth.currentUser;
  Session? get currentSession => _supabase.auth.currentSession;
  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;

  Future<bool> emailExists(String email) async {
    final result = await _supabase.rpc(
      'email_exists',
      params: {'p_email': email.trim()},
    );
    return result == true;
  }

  Future<AuthResponse> signInWithGoogle({required bool isRegisterMode}) async {
    if (!SupabaseConfig.isGoogleAuthConfigured) {
      throw const AuthException(
        'Falta configurar googleWebClientId en lib/core/config/supabase_config.dart.',
      );
    }

    final googleSignIn = GoogleSignIn(
      clientId: SupabaseConfig.googleIosClientId.isEmpty
          ? null
          : SupabaseConfig.googleIosClientId,
      serverClientId: SupabaseConfig.googleWebClientId,
      scopes: const ['email', 'profile', 'openid'],
    );

    await googleSignIn.signOut();
    final googleUser = await googleSignIn.signIn();
    if (googleUser == null) {
      throw const AuthException('Inicio de sesión cancelado por el usuario.');
    }

    final exists = await emailExists(googleUser.email);

    if (!isRegisterMode && !exists) {
      await googleSignIn.signOut();
      throw const AuthException(
        'No tienes una cuenta registrada con este correo de Gmail. Primero debes registrarte en "CREAR CUENTA".',
      );
    }

    if (isRegisterMode && exists) {
      await googleSignIn.signOut();
      throw const AuthException(
        'Este correo de Gmail ya está registrado. Cambia a "INICIAR SESIÓN" para ingresar.',
      );
    }

    final googleAuth = await googleUser.authentication;
    final idToken = googleAuth.idToken;
    final accessToken = googleAuth.accessToken;

    if (idToken == null || accessToken == null) {
      throw const AuthException(
        'No se recibieron los tokens de Google OAuth. Verifica el Web Client ID y el SHA-1 en Google Cloud.',
      );
    }

    return _supabase.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
      accessToken: accessToken,
    );
  }

  Future<AuthResponse> signUpWithEmail({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final exists = await emailExists(email);
    if (exists) {
      throw const AuthException(
        'Este correo ya tiene una cuenta registrada. Cambia a "INICIAR SESIÓN".',
      );
    }

    return _supabase.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'full_name': fullName.trim()},
    );
  }

  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final exists = await emailExists(email);
    if (!exists) {
      throw const AuthException(
        'No tienes una cuenta registrada con este correo. Primero debes registrarte en "CREAR CUENTA".',
      );
    }

    return _supabase.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<CustomerProfile?> fetchCurrentProfile() async {
    final user = currentUser;
    if (user == null) return null;

    final data = await _supabase
        .from('profiles')
        .select('id, email, full_name, avatar_url, role')
        .eq('id', user.id)
        .maybeSingle();

    if (data == null) return null;
    return CustomerProfile.fromMap(data);
  }

  Future<void> signOut() async {
    try {
      await GoogleSignIn().signOut();
    } catch (_) {
      // Ignorar si la sesión no proviene de Google Sign-In
    }
    await _supabase.auth.signOut();
  }
}
