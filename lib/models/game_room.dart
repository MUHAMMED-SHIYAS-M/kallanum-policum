import 'game_role.dart';
import 'player.dart';

/// Lifecycle phase of a multiplayer match.
enum GamePhase {
  lobby,
  roleReveal,
  policeGuessing,
  roundResult,
  matchFinished;

  static GamePhase fromString(String? value) {
    for (final phase in values) {
      if (phase.name == value) return phase;
    }
    return GamePhase.lobby;
  }
}

/// Complete outcome summary for a single finished round.
class RoundResult {
  final int roundNumber;
  final String policePlayerId;
  final String kallanPlayerId;
  final String? suspectedPlayerId;
  final bool isPoliceCorrect;
  final bool timedOut;
  final Map<String, GameRole> revealedRoles;
  final Map<String, int> roundScores;

  const RoundResult({
    required this.roundNumber,
    required this.policePlayerId,
    required this.kallanPlayerId,
    required this.suspectedPlayerId,
    required this.isPoliceCorrect,
    this.timedOut = false,
    required this.revealedRoles,
    required this.roundScores,
  });

  Map<String, dynamic> toJson() => {
        'roundNumber': roundNumber,
        'policePlayerId': policePlayerId,
        'kallanPlayerId': kallanPlayerId,
        'suspectedPlayerId': suspectedPlayerId,
        'isPoliceCorrect': isPoliceCorrect,
        'timedOut': timedOut,
        'revealedRoles': revealedRoles.map((k, v) => MapEntry(k, v.toJson())),
        'roundScores': roundScores,
      };

  factory RoundResult.fromJson(Map<String, dynamic> json) {
    final rawRoles =
        (json['revealedRoles'] as Map<String, dynamic>? ?? const {});
    final rawScores = (json['roundScores'] as Map<String, dynamic>? ?? const {});
    return RoundResult(
      roundNumber: (json['roundNumber'] as num?)?.toInt() ?? 1,
      policePlayerId: json['policePlayerId'] as String? ?? '',
      kallanPlayerId: json['kallanPlayerId'] as String? ?? '',
      suspectedPlayerId: json['suspectedPlayerId'] as String?,
      isPoliceCorrect: json['isPoliceCorrect'] as bool? ?? false,
      timedOut: json['timedOut'] as bool? ?? false,
      revealedRoles: rawRoles.map(
        (k, v) => MapEntry(k, GameRole.fromJson(v as Map<String, dynamic>)),
      ),
      roundScores: rawScores.map((k, v) => MapEntry(k, (v as num).toInt())),
    );
  }
}

/// Full room & match configuration and state shared across host/clients.
class GameRoom {
  final String roomCode;
  final String roomName;
  final String hostIp;
  final int port;
  final int maxPlayers;
  final int totalRounds; // 5, 10, or 0 for unlimited
  final int currentRound;
  final int roundDurationSeconds; // 0 = unlimited
  final int remainingSeconds;
  final bool allowDuplicateCustomRoles;
  final bool lockDefaultPoints;
  final GamePhase phase;
  final List<Player> players;
  final List<GameRole> roles;
  final RoundResult? lastRoundResult;
  final List<RoundResult> roundHistory;

  const GameRoom({
    required this.roomCode,
    required this.roomName,
    required this.hostIp,
    required this.port,
    this.maxPlayers = 10,
    this.totalRounds = 5,
    this.currentRound = 0,
    this.roundDurationSeconds = 0,
    this.remainingSeconds = 0,
    this.allowDuplicateCustomRoles = false,
    this.lockDefaultPoints = true,
    this.phase = GamePhase.lobby,
    this.players = const [],
    this.roles = const [],
    this.lastRoundResult,
    this.roundHistory = const [],
  });

  bool get isUnlimitedRounds => totalRounds == 0;
  bool get hasMoreRounds => isUnlimitedRounds || currentRound < totalRounds;

  List<Player> get sortedLeaderboard {
    final copy = List<Player>.from(players);
    copy.sort((a, b) => b.totalScore.compareTo(a.totalScore));
    return copy;
  }

  GameRoom copyWith({
    String? roomCode,
    String? roomName,
    String? hostIp,
    int? port,
    int? maxPlayers,
    int? totalRounds,
    int? currentRound,
    int? roundDurationSeconds,
    int? remainingSeconds,
    bool? allowDuplicateCustomRoles,
    bool? lockDefaultPoints,
    GamePhase? phase,
    List<Player>? players,
    List<GameRole>? roles,
    RoundResult? lastRoundResult,
    bool clearLastRoundResult = false,
    List<RoundResult>? roundHistory,
  }) {
    return GameRoom(
      roomCode: roomCode ?? this.roomCode,
      roomName: roomName ?? this.roomName,
      hostIp: hostIp ?? this.hostIp,
      port: port ?? this.port,
      maxPlayers: maxPlayers ?? this.maxPlayers,
      totalRounds: totalRounds ?? this.totalRounds,
      currentRound: currentRound ?? this.currentRound,
      roundDurationSeconds: roundDurationSeconds ?? this.roundDurationSeconds,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      allowDuplicateCustomRoles:
          allowDuplicateCustomRoles ?? this.allowDuplicateCustomRoles,
      lockDefaultPoints: lockDefaultPoints ?? this.lockDefaultPoints,
      phase: phase ?? this.phase,
      players: players ?? this.players,
      roles: roles ?? this.roles,
      lastRoundResult: clearLastRoundResult
          ? null
          : (lastRoundResult ?? this.lastRoundResult),
      roundHistory: roundHistory ?? this.roundHistory,
    );
  }

  Map<String, dynamic> toJson() => {
        'roomCode': roomCode,
        'roomName': roomName,
        'hostIp': hostIp,
        'port': port,
        'maxPlayers': maxPlayers,
        'totalRounds': totalRounds,
        'currentRound': currentRound,
        'roundDurationSeconds': roundDurationSeconds,
        'remainingSeconds': remainingSeconds,
        'allowDuplicateCustomRoles': allowDuplicateCustomRoles,
        'lockDefaultPoints': lockDefaultPoints,
        'phase': phase.name,
        'players': players.map((p) => p.toJson()).toList(),
        'roles': roles.map((r) => r.toJson()).toList(),
        'lastRoundResult': lastRoundResult?.toJson(),
        'roundHistory': roundHistory.map((h) => h.toJson()).toList(),
      };

  factory GameRoom.fromJson(Map<String, dynamic> json) {
    final rawPlayers = json['players'] as List<dynamic>? ?? const [];
    final rawRoles = json['roles'] as List<dynamic>? ?? const [];
    final rawHistory = json['roundHistory'] as List<dynamic>? ?? const [];
    return GameRoom(
      roomCode: json['roomCode'] as String? ?? '',
      roomName: json['roomName'] as String? ?? 'Kallanum Policum',
      hostIp: json['hostIp'] as String? ?? '',
      port: (json['port'] as num?)?.toInt() ?? 45454,
      maxPlayers: (json['maxPlayers'] as num?)?.toInt() ?? 10,
      totalRounds: (json['totalRounds'] as num?)?.toInt() ?? 5,
      currentRound: (json['currentRound'] as num?)?.toInt() ?? 0,
      roundDurationSeconds:
          (json['roundDurationSeconds'] as num?)?.toInt() ?? 0,
      remainingSeconds: (json['remainingSeconds'] as num?)?.toInt() ?? 0,
      allowDuplicateCustomRoles:
          json['allowDuplicateCustomRoles'] as bool? ?? false,
      lockDefaultPoints: json['lockDefaultPoints'] as bool? ?? true,
      phase: GamePhase.fromString(json['phase'] as String?),
      players: rawPlayers
          .map((e) => Player.fromJson(e as Map<String, dynamic>))
          .toList(),
      roles: rawRoles
          .map((e) => GameRole.fromJson(e as Map<String, dynamic>))
          .toList(),
      lastRoundResult: json['lastRoundResult'] != null
          ? RoundResult.fromJson(
              json['lastRoundResult'] as Map<String, dynamic>)
          : null,
      roundHistory: rawHistory
          .map((e) => RoundResult.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
