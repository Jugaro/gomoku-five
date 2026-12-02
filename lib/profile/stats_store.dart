import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../game/board.dart';
import '../settings/app_settings.dart';

class StatsData {
  const StatsData({
    this.aiWins = const {},
    this.aiLosses = const {},
    this.onlineWins = 0,
    this.onlineLosses = 0,
    this.totalMoves = 0,
    this.lastGameAt,
  });

  final Map<AiDifficulty, int> aiWins;
  final Map<AiDifficulty, int> aiLosses;
  final int onlineWins;
  final int onlineLosses;
  final int totalMoves;
  final DateTime? lastGameAt;

  int aiWinsFor(AiDifficulty difficulty) => aiWins[difficulty] ?? 0;

  int aiLossesFor(AiDifficulty difficulty) => aiLosses[difficulty] ?? 0;

  int get totalGames =>
      aiWins.values.fold<int>(0, (sum, value) => sum + value) +
      aiLosses.values.fold<int>(0, (sum, value) => sum + value) +
      onlineWins +
      onlineLosses;
}

class StatsOutcome {
  const StatsOutcome({
    required this.vsAi,
    required this.won,
    required this.moves,
  });

  final bool vsAi;
  final bool won;
  final int moves;
}

StatsOutcome? statsOutcomeForGame(
  GameState state, {
  required bool vsAi,
  Player? localColor,
}) {
  if (!state.isOver) return null;
  final color = vsAi ? Player.black : localColor;
  if (color == null) return null;
  return StatsOutcome(
    vsAi: vsAi,
    won: state.winner == color,
    moves: state.history.length,
  );
}

class StatsStore {
  static const String _aiWinsPrefix = 'stats.aiWins.';
  static const String _aiLossesPrefix = 'stats.aiLosses.';
  static const String _onlineWinsKey = 'stats.onlineWins';
  static const String _onlineLossesKey = 'stats.onlineLosses';
  static const String _totalMovesKey = 'stats.totalMoves';
  static const String _lastGameAtKey = 'stats.lastGameAt';
  static const String _recordedGamesKey = 'stats.recordedGames';
  static const int _maxRecordedGames = 100;

  Future<StatsData> load() async {
    final preferences = await SharedPreferences.getInstance();
    return StatsData(
      aiWins: _difficultyCounters(preferences, _aiWinsPrefix),
      aiLosses: _difficultyCounters(preferences, _aiLossesPrefix),
      onlineWins: _intValue(preferences, _onlineWinsKey),
      onlineLosses: _intValue(preferences, _onlineLossesKey),
      totalMoves: _intValue(preferences, _totalMovesKey),
      lastGameAt: _dateValue(preferences.get(_lastGameAtKey)),
    );
  }

  Future<StatsData> recordAiGame({
    required AiDifficulty difficulty,
    required bool won,
    required int moves,
    DateTime? at,
  }) {
    final prefix = won ? _aiWinsPrefix : _aiLossesPrefix;
    return _record(counterKey: '$prefix${difficulty.name}', moves: moves, at: at);
  }

  Future<StatsData> recordOnlineGame({
    required String gameId,
    required bool won,
    required int moves,
    DateTime? at,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final recorded = preferences.getStringList(_recordedGamesKey) ?? const [];
    if (recorded.contains(gameId)) return load();
    final updated = [...recorded, gameId];
    if (updated.length > _maxRecordedGames) {
      updated.removeRange(0, updated.length - _maxRecordedGames);
    }
    await preferences.setStringList(_recordedGamesKey, updated);
    return _record(
      counterKey: won ? _onlineWinsKey : _onlineLossesKey,
      moves: moves,
      at: at,
    );
  }

  Future<StatsData> _record({
    required String counterKey,
    required int moves,
    DateTime? at,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setInt(counterKey, _intValue(preferences, counterKey) + 1);
    await preferences.setInt(
      _totalMovesKey,
      _intValue(preferences, _totalMovesKey) + max(0, moves),
    );
    await preferences.setString(
      _lastGameAtKey,
      (at ?? DateTime.now()).toIso8601String(),
    );
    return load();
  }

  static Map<AiDifficulty, int> _difficultyCounters(
    SharedPreferences preferences,
    String prefix,
  ) {
    return {
      for (final difficulty in AiDifficulty.values)
        difficulty: _intValue(preferences, '$prefix${difficulty.name}'),
    };
  }

  static int _intValue(SharedPreferences preferences, String key) {
    final value = preferences.get(key);
    return value is int ? value : 0;
  }

  static DateTime? _dateValue(Object? value) {
    if (value is! String) return null;
    return DateTime.tryParse(value);
  }
}
