import '../game/board.dart';

class OnlineGame {
  const OnlineGame({
    required this.id,
    required this.players,
    required this.nicknames,
    required this.currentPlayer,
    required this.moves,
    required this.active,
    this.blackOnline = false,
    this.whiteOnline = false,
    this.blackLastSeen,
    this.whiteLastSeen,
    this.updatedAt,
  });

  final String id;
  final List<String> players;
  final Map<String, String> nicknames;
  final Player currentPlayer;
  final List<Pos> moves;
  final bool active;
  final bool blackOnline;
  final bool whiteOnline;
  final DateTime? blackLastSeen;
  final DateTime? whiteLastSeen;
  final DateTime? updatedAt;

  Player colorFor(String uid) =>
      players.first == uid ? Player.black : Player.white;

  String nicknameFor(String uid) => nicknames[uid] ?? 'Игрок';

  bool isPlayerOnline(
    String uid, {
    DateTime? now,
    Duration timeout = const Duration(seconds: 45),
  }) {
    final online = uid == players.first ? blackOnline : whiteOnline;
    final lastSeen = uid == players.first ? blackLastSeen : whiteLastSeen;
    if (!online || lastSeen == null) return false;
    return (now ?? DateTime.now()).difference(lastSeen) <= timeout;
  }

  bool isPlayerExplicitlyOffline(String uid) {
    return !(uid == players.first ? blackOnline : whiteOnline);
  }

  GameState toGameState() {
    final state = GameState();
    for (final move in moves) {
      state.place(move);
    }
    return state;
  }
}

class GameInvite {
  const GameInvite({
    required this.id,
    required this.fromUid,
    required this.toUid,
    required this.fromNickname,
    required this.status,
    this.gameId,
    this.createdAt,
  });

  final String id;
  final String fromUid;
  final String toUid;
  final String fromNickname;
  final String status;
  final String? gameId;
  final DateTime? createdAt;
}

abstract class OnlineBackend {
  Stream<String?> watchRandomMatch();
  Future<void> startRandomSearch();
  Future<void> cancelRandomSearch();

  Stream<List<GameInvite>> watchIncomingInvitations();
  Stream<List<GameInvite>> watchAcceptedInvitations();
  Future<void> sendInvitation(String nickname);
  Future<String> acceptInvitation(String invitationId);
  Future<void> declineInvitation(String invitationId);

  Stream<OnlineGame> watchGame(String gameId);
  Future<OnlineGame?> findActiveGame();
  Future<void> setPresence(String gameId, bool online);
  Future<void> makeMove(String gameId, Pos move);
}
