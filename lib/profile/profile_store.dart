import 'package:shared_preferences/shared_preferences.dart';

import 'nickname_validator.dart';

class ProfileStore {
  static const String _nicknameKey = 'profile.nickname';
  static const String _handledAcceptedGamesKey = 'profile.handledAcceptedGames';
  static const int _maxHandledAcceptedGames = 50;

  Future<String?> loadNickname() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getString(_nicknameKey);
  }

  Future<void> saveNickname(String nickname) async {
    final canonicalNickname = NicknameValidator.normalize(nickname);
    final error = NicknameValidator.validate(canonicalNickname);
    if (error != null) {
      throw ArgumentError.value(nickname, 'nickname', error);
    }

    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_nicknameKey, canonicalNickname);
  }

  Future<void> clearNickname() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_nicknameKey);
  }

  Future<Set<String>> loadHandledAcceptedGames() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getStringList(_handledAcceptedGamesKey)?.toSet() ??
        <String>{};
  }

  Future<void> markAcceptedGameHandled(String gameId) async {
    if (gameId.isEmpty) return;
    final preferences = await SharedPreferences.getInstance();
    final handled = await loadHandledAcceptedGames()..add(gameId);
    final values = handled.toList();
    if (values.length > _maxHandledAcceptedGames) {
      values.removeRange(0, values.length - _maxHandledAcceptedGames);
    }
    await preferences.setStringList(_handledAcceptedGamesKey, values);
  }

  Future<void> clearHandledAcceptedGames() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_handledAcceptedGamesKey);
  }
}
