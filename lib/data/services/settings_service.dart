import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsService extends ChangeNotifier {
  static const String _nicknameKey = 'bely_monopoly_player_nickname_v1';
  static const String defaultNickname = 'Игрок';

  String _nickname = defaultNickname;
  String get nickname => _nickname;

  bool _loaded = false;
  bool get isLoaded => _loaded;

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_nicknameKey)?.trim();
    if (saved != null && saved.isNotEmpty) {
      _nickname = saved;
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> setNickname(String value) async {
    final cleaned = value.trim();
    final effective = cleaned.isEmpty ? defaultNickname : cleaned;
    _nickname = effective;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_nicknameKey, effective);
  }
}
