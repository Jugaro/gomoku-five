import 'dart:async';

import 'package:flutter/foundation.dart';

import 'online_backend.dart';

class AcceptedGamesCoordinator {
  AcceptedGamesCoordinator({
    required this._backend,
    required this._openGame,
  });

  final OnlineBackend _backend;
  final bool Function(String gameId) _openGame;
  final _openedGameIds = <String>{};
  final _retryTimers = <String, Timer>{};
  StreamSubscription<List<GameInvite>>? _subscription;

  void start() {
    if (_subscription != null) return;
    _subscription = _backend.watchAcceptedInvitations().listen(
      _onAcceptedInvitations,
      onError: (Object error) {
        debugPrint('Accepted invitations stream error: $error');
      },
    );
  }

  void _onAcceptedInvitations(List<GameInvite> invitations) {
    for (final invitation in invitations) {
      final gameId = invitation.gameId;
      if (invitation.status != 'accepted' ||
          gameId == null ||
          gameId.isEmpty ||
          _openedGameIds.contains(gameId) ||
          _retryTimers.containsKey(gameId)) {
        continue;
      }
      _openWithRetry(gameId, attempt: 0);
      break;
    }
  }

  void _openWithRetry(String gameId, {required int attempt}) {
    _retryTimers.remove(gameId);
    if (!_openedGameIds.add(gameId)) return;
    final opened = _openGame(gameId);
    if (opened) return;
    _openedGameIds.remove(gameId);
    if (attempt >= 5) {
      debugPrint('Accepted game $gameId could not be opened');
      return;
    }
    _retryTimers[gameId] = Timer(const Duration(seconds: 1), () {
      _openWithRetry(gameId, attempt: attempt + 1);
    });
  }

  Future<void> dispose() async {
    for (final timer in _retryTimers.values) {
      timer.cancel();
    }
    _retryTimers.clear();
    await _subscription?.cancel();
    _subscription = null;
  }
}
