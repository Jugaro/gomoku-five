import 'package:flutter_test/flutter_test.dart';
import 'package:gomoku5/services/accepted_games_coordinator.dart';
import 'package:gomoku5/services/online_backend.dart';

import 'fake_online_backend.dart';

void main() {
  const invite = GameInvite(
    id: 'outgoing-1',
    fromUid: 'me',
    toUid: 'opponent',
    fromNickname: 'Игрок_5',
    status: 'accepted',
    gameId: 'game-1',
  );

  test('принятое приглашение открывает игру отправителя один раз', () async {
    final backend = FakeOnlineBackend();
    final opened = <String>[];
    final coordinator = AcceptedGamesCoordinator(
      backend: backend,
      openGame: (gameId) {
        opened.add(gameId);
        return true;
      },
    );
    coordinator.start();

    backend.emitAcceptedInvitations([invite]);
    await Future<void>.delayed(Duration.zero);
    backend.emitAcceptedInvitations([invite]);
    await Future<void>.delayed(Duration.zero);

    expect(opened, ['game-1']);
    await coordinator.dispose();
    await backend.close();
  });

  test('из нескольких accepted открывает самую свежую игру', () async {
    final backend = FakeOnlineBackend();
    final opened = <String>[];
    final coordinator = AcceptedGamesCoordinator(
      backend: backend,
      openGame: (gameId) {
        opened.add(gameId);
        return true;
      },
    );
    coordinator.start();
    final now = DateTime.now();

    backend.emitAcceptedInvitations([
      GameInvite(
        id: 'old',
        fromUid: 'me',
        toUid: 'opponent',
        fromNickname: 'Игрок_5',
        status: 'accepted',
        gameId: 'old-game',
        createdAt: now.subtract(const Duration(minutes: 1)),
      ),
      GameInvite(
        id: 'new',
        fromUid: 'me',
        toUid: 'opponent',
        fromNickname: 'Игрок_5',
        status: 'accepted',
        gameId: 'new-game',
        createdAt: now,
      ),
    ]);
    await Future<void>.delayed(Duration.zero);

    expect(opened, ['new-game']);
    await coordinator.dispose();
    await backend.close();
  });

  test('pending и приглашения без gameId не открывают игру', () async {
    final backend = FakeOnlineBackend();
    final opened = <String>[];
    final coordinator = AcceptedGamesCoordinator(
      backend: backend,
      openGame: (gameId) {
        opened.add(gameId);
        return true;
      },
    );
    coordinator.start();

    backend.emitAcceptedInvitations([
      const GameInvite(
        id: 'outgoing-1',
        fromUid: 'me',
        toUid: 'opponent',
        fromNickname: 'Игрок_5',
        status: 'pending',
      ),
    ]);
    await Future<void>.delayed(Duration.zero);

    expect(opened, isEmpty);
    await coordinator.dispose();
    await backend.close();
  });

  test('повторяет открытие, если навигатор ещё не готов', () async {
    final backend = FakeOnlineBackend();
    var attempts = 0;
    final coordinator = AcceptedGamesCoordinator(
      backend: backend,
      openGame: (_) {
        attempts++;
        return attempts > 1;
      },
    );
    coordinator.start();

    backend.emitAcceptedInvitations([invite]);
    await Future<void>.delayed(Duration.zero);
    expect(attempts, 1);

    await Future<void>.delayed(const Duration(seconds: 2));
    expect(attempts, 2);

    await coordinator.dispose();
    await backend.close();
  });
}
