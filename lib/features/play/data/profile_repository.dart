import 'package:shared_preferences/shared_preferences.dart';
import 'package:voice_checkers/features/play/domain/name_generator.dart';

/// Persists the local player's display name using SharedPreferences.
class ProfileRepository {
  static const _nameKey = 'player_name';

  final _generator = const NameGenerator();

  /// Returns the saved name, or generates and saves a fresh random one.
  Future<String> loadName() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_nameKey);
    if (saved != null && saved.isNotEmpty) return saved;
    final name = _generator.generate();
    await prefs.setString(_nameKey, name);
    return name;
  }

  Future<void> saveName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_nameKey, name.trim());
  }
}
