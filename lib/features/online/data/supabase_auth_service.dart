import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voice_checkers/features/online/domain/auth_service.dart';

/// Anonymous Supabase authentication.
///
/// Sessions are persisted across restarts by the Supabase SDK, so
/// [signInIfNeeded] is a no-op when a valid session already exists.
class SupabaseAuthService implements AuthService {
  SupabaseAuthService({required SupabaseClient client}) : _client = client;

  final SupabaseClient _client;

  @override
  Future<void> signInIfNeeded() async {
    if (_client.auth.currentUser == null) {
      await _client.auth.signInAnonymously();
    }
  }

  @override
  String? get currentUserId => _client.auth.currentUser?.id;
}
