abstract final class SupabaseConfig {
  /// DEBE ser exactamente igual a NEXT_PUBLIC_SUPABASE_URL en noelito-admin/.env.local
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://exehvtcxxjxdksvufmjr.supabase.co',
  );

  /// DEBE ser exactamente igual a NEXT_PUBLIC_SUPABASE_ANON_KEY en noelito-admin/.env.local
  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_4qvvdW_clK36Qr1GAhHM2g_YXvQFZ1h',
  );

  /// Client ID de tipo "Web application" de Google Cloud Console (el mismo usado en Supabase)
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue: '316177370818-0v4usm5me99u5gcrk79brhg2kd90vemi.apps.googleusercontent.com',
  );

  /// Opcional: solo requerido si compilas en iOS
  static const String googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
    defaultValue: '',
  );

  static bool get isConfigured {
    return url.startsWith('https://') &&
        !url.contains('TU-PROYECTO') &&
        anonKey.isNotEmpty &&
        !anonKey.contains('TU_CLAVE');
  }

  static bool get isGoogleAuthConfigured {
    return googleWebClientId.endsWith('.apps.googleusercontent.com') &&
        !googleWebClientId.contains('TU_WEB_CLIENT_ID');
  }
}
