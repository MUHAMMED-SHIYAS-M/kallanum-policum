import 'dart:async';

import '../models/game_role.dart';
import '../models/game_room.dart';
import '../models/player.dart';
import 'role_manager.dart';
import 'score_manager.dart';

/// Host-side authoritative game state machine for Kallanum Policum.
class GameEngine {
  GameEngine({
    required GameRoom initialRoom,
    RoleManager? roleManager,
    ScoreManager? scoreManager,
    this.onStateChanged,
  })  : _room = initialRoom,
        _roleManager = roleManager ?? RoleManager(),
        _scoreManager = scoreManager ?? const ScoreManager();

  GameRoom _room;
  final RoleManager _roleManager;
  final ScoreManager _scoreManager;
  final void Function(GameRoom room, Map<String, GameRole> assignments)?
      onStateChanged;

  Map<String, GameRole> _currentAssignments = {};
  Timer? _roundTimer;

  GameRoom get room => _room;
  Map<String, GameRole> get currentAssignments =>
      Map.unmodifiable(_currentAssignments);

  RoleSetupValidation validateCurrentSetup() {
    return _roleManager.validateSetup(
      playerCount: _room.players.length,
      roles: _room.roles,
      allowDuplicateCustomRoles: _room.allowDuplicateCustomRoles,
    );
  }

  void updateRoomSettings({
    String? roomName,
    int? maxPlayers,
    int? totalRounds,
    int? roundDurationSeconds,
    bool? allowDuplicateCustomRoles,
    bool? lockDefaultPoints,
    List<GameRole>? roles,
  }) {
    final effectiveRoles = roles ?? _room.roles;
    final adjustedRoles = lockDefaultPoints != null
        ? effectiveRoles
            .map((r) => r.isMandatory ? r.copyWith(isLocked: lockDefaultPoints) : r)
            .toList()
        : effectiveRoles;

    _room = _room.copyWith(
      roomName: roomName,
      maxPlayers: maxPlayers,
      totalRounds: totalRounds,
      roundDurationSeconds: roundDurationSeconds,
      allowDuplicateCustomRoles: allowDuplicateCustomRoles,
      lockDefaultPoints: lockDefaultPoints,
      roles: adjustedRoles,
    );
    _emit();
  }

  void addPlayer(Player player) {
    final existingIdx = _room.players.indexWhere((p) => p.id == player.id);
    final updated = List<Player>.from(_room.players);
    if (existingIdx >= 0) {
      updated[existingIdx] = updated[existingIdx].copyWith(
        name: player.name,
        isConnected: true,
      );
    } else {
      updated.add(player);
    }
    _room = _room.copyWith(players: updated);
    _emit();
  }

  void removeOrDisconnectPlayer(String playerId, {bool removeInLobby = true}) {
    if (_room.phase == GamePhase.lobby && removeInLobby) {
      final updated = _room.players.where((p) => p.id != playerId).toList();
      _room = _room.copyWith(players: updated);
    } else {
      final updated = _room.players
          .map((p) => p.id == playerId ? p.copyWith(isConnected: false) : p)
          .toList();
      _room = _room.copyWith(players: updated);
    }
    _emit();
  }

  /// Starts round 1 (or next round) and distributes secret roles.
  void startNextRound() {
    _cancelTimer();

    final nextRoundNumber =
        _room.phase == GamePhase.lobby ? 1 : _room.currentRound + 1;

    _currentAssignments = _roleManager.distributeRoles(
      players: _room.players,
      roles: _room.roles,
      allowDuplicateCustomRoles: _room.allowDuplicateCustomRoles,
    );

    final resetPlayers = _room.players
        .map((p) => p.copyWith(hasViewedRole: false))
        .toList();

    _room = _room.copyWith(
      currentRound: nextRoundNumber,
      phase: GamePhase.roleReveal,
      players: resetPlayers,
      remainingSeconds: _room.roundDurationSeconds,
      clearLastRoundResult: true,
    );
    _emit();
  }

  /// Marks a player as having viewed their secret character card.
  void markPlayerViewedRole(String playerId) {
    if (_room.phase != GamePhase.roleReveal) return;
    final updated = _room.players
        .map((p) => p.id == playerId ? p.copyWith(hasViewedRole: true) : p)
        .toList();
    _room = _room.copyWith(players: updated);

    final allViewed = updated.every((p) => !p.isConnected || p.hasViewedRole);
    if (allViewed) {
      beginPoliceGuessing();
    } else {
      _emit();
    }
  }

  /// Transitions to the common game screen where Police identifies the Kallan.
  void beginPoliceGuessing() {
    if (_room.phase == GamePhase.policeGuessing) return;
    _cancelTimer();
    _room = _room.copyWith(
      phase: GamePhase.policeGuessing,
      remainingSeconds: _room.roundDurationSeconds,
    );
    _startRoundTimerIfConfigured();
    _emit();
  }

  /// Submits the Police's suspected Kallan choice (validated by Host).
  bool submitPoliceGuess({
    required String actingPlayerId,
    required String suspectedPlayerId,
  }) {
    if (_room.phase != GamePhase.policeGuessing) return false;
    final actingRole = _currentAssignments[actingPlayerId];
    if (actingRole?.mandatoryType != MandatoryRoleType.police) {
      return false;
    }
    if (actingPlayerId == suspectedPlayerId) {
      return false;
    }
    final validSuspect =
        _room.players.any((p) => p.id == suspectedPlayerId) &&
            _currentAssignments.containsKey(suspectedPlayerId);
    if (!validSuspect) {
      return false;
    }
    _resolveRound(suspectedPlayerId: suspectedPlayerId, timedOut: false);
    return true;
  }

  void _resolveRound({
    required String? suspectedPlayerId,
    required bool timedOut,
  }) {
    _cancelTimer();
    final result = _scoreManager.evaluateRound(
      roundNumber: _room.currentRound,
      players: _room.players,
      assignments: _currentAssignments,
      suspectedPlayerId: suspectedPlayerId,
      timedOut: timedOut,
    );
    final updatedPlayers = _scoreManager.applyScores(_room.players, result);
    final updatedHistory = [..._room.roundHistory, result];

    _room = _room.copyWith(
      phase: GamePhase.roundResult,
      players: updatedPlayers,
      lastRoundResult: result,
      roundHistory: updatedHistory,
      remainingSeconds: 0,
    );
    _emit();
  }

  void finishMatch() {
    _cancelTimer();
    _room = _room.copyWith(phase: GamePhase.matchFinished);
    _emit();
  }

  /// Resets scores for a brand new match in the same room.
  void resetToLobby() {
    _cancelTimer();
    _currentAssignments = {};
    final resetPlayers = _room.players
        .map(
          (p) => p.copyWith(
            totalScore: 0,
            lastRoundScore: 0,
            hasViewedRole: false,
          ),
        )
        .toList();
    _room = _room.copyWith(
      currentRound: 0,
      phase: GamePhase.lobby,
      players: resetPlayers,
      clearLastRoundResult: true,
      roundHistory: const [],
      remainingSeconds: 0,
    );
    _emit();
  }

  void _startRoundTimerIfConfigured() {
    if (_room.roundDurationSeconds <= 0) return;
    _roundTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_room.phase != GamePhase.policeGuessing) {
        timer.cancel();
        return;
      }
      final next = _room.remainingSeconds - 1;
      if (next <= 0) {
        timer.cancel();
        _resolveRound(suspectedPlayerId: null, timedOut: true);
      } else {
        _room = _room.copyWith(remainingSeconds: next);
        _emit();
      }
    });
  }

  void _cancelTimer() {
    _roundTimer?.cancel();
    _roundTimer = null;
  }

  void _emit() {
    onStateChanged?.call(_room, _currentAssignments);
  }

  void dispose() {
    _cancelTimer();
  }
}
