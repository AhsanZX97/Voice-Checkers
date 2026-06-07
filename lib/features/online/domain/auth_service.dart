/// Provides anonymous authentication backed by Supabase.
abstract interface class AuthService {
  /// Signs in anonymously if no session exists, giving the device a stable UUID.
  Future<void> signInIfNeeded();

  /// The authenticated user's ID, or null if not yet signed in.
  String? get currentUserId;
}
