/// Supabase project credentials.
///
/// Replace the placeholder values with your real project URL and anon key
/// from the Supabase dashboard (Settings → API).
///
/// The anon/publishable key is safe to ship in the client bundle.
/// Never put the service_role key in client code.
class SupabaseConfig {
  const SupabaseConfig._();

  static const String url = 'YOUR_SUPABASE_URL';
  static const String anonKey = 'YOUR_SUPABASE_ANON_KEY';
}
