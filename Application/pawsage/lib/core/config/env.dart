/// Values `--dart-define-from-file=env.json` se aati hain.
/// Run: flutter run --dart-define-from-file=env.json
class Env {
  Env._();

  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  static const passwordResetRedirect = 'pawsage://reset-password';
  static const emailVerificationRedirect = 'pawsage://auth-callback';
}
