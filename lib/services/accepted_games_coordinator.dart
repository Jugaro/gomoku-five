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
    GameInvite? latest;
    for (final invitation in invitations) {
      if (invitation.status != 'accepted' || invitation.gameId == null) {
        continue;
      }
      if (latest == null || _isNewer(invitation, latest)) latest = invitation;
    }
    final gameId = latest?.gameId;
    if (gameId == null ||
        gameId.isEmpty ||
        _openedGameIds.contains(gameId) ||
        _retryTimers.containsKey(gameId)) {
      return;
    }
    _openWithRetry(gameId, attempt: 0);
  }

  bool _isNewer(GameInvite candidate, GameInvite current) {
    final candidateTime = candidate.createdAt;
    final currentTime = current.createdAt;
    if (candidateTime == null) return false;
    if (currentTime == null) return true;
    return candidateTime.isAfter(currentTime);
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
