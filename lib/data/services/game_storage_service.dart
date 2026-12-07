import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class GameStorageService {
  static const String _savedGameKey = 'bely_monopoly_saved_game_v1';

  Future<bool> hasSavedGame() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_savedGameKey);
    return raw != null && raw.isNotEmpty;
  }

  Future<Map<String, dynamic>?> loadSavedGame() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_savedGameKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {
      await clearSavedGame();
    }
    return null;
  }

  Future<void> saveGame(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_savedGameKey, jsonEncode(data));
  }

  Future<void> clearSavedGame() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_savedGameKey);
  }
}
