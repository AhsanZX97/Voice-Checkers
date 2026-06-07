import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:voice_checkers/app.dart';
import 'package:voice_checkers/core/config/supabase_config.dart';
import 'package:voice_checkers/features/online/data/supabase_auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.anonKey,
  );

  // Establish a stable anonymous identity for this device.
  final auth = SupabaseAuthService(client: Supabase.instance.client);
  await auth.signInIfNeeded();

  runApp(const VoiceCheckersApp());
}
