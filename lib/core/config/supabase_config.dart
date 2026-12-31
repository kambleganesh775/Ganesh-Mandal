/// Public Supabase configuration.
///
/// SECURITY:
/// - Only the public `SUPABASE_URL` and public publishable key (`sb_publishable_...`) belong here.
/// - NEVER embed `service_role` or `sb_secret_...` keys in client code.
///
/// Uses `--dart-define` / `--dart-define-from-file=.env.json` overrides when provided,
/// with your configured project URL and publishable key as defaults so running directly
/// from VS Code or Android Studio works out of the box.
class SupabaseConfig {
  SupabaseConfig._();

  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://hhycpmdcgnhwsnpcpayj.supabase.co',
  );
  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_DJW-5Qz212H90BVLXnmfAg_RgabcyYS',
  );

  /// Deep link used for email verification & password reset redirects back into the native app.
  /// Must be added to Supabase Dashboard → Authentication → URL Configuration → Redirect URLs.
  static const String authRedirectUrl = 'com.gopalkrishna.mandal://login-callback';

  static bool get isConfigured =>
      url.trim().isNotEmpty &&
      anonKey.trim().isNotEmpty &&
      !url.contains('YOUR_PROJECT_REF') &&
      !anonKey.contains('YOUR_SUPABASE_ANON');
}
