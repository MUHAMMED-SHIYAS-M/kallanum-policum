import '../models/game_role.dart';
import '../models/game_room.dart';
import '../models/player.dart';

/// Computes round scores and updates cumulative player standings.
class ScoreManager {
  const ScoreManager();

  /// Resolves a round when Police accuses [suspectedPlayerId] (or null on timeout).
  ///
  /// Scoring rules:
  /// - Supporting characters (Raja, Manthri, custom characters) always earn
  ///   their configured points.
  /// - If Police identifies the Kallan: Police earns Police points, Kallan earns
  ///   Kallan points (usually 0).
  /// - If Police picks the wrong player or times out: Police earns 0, and
  ///   Kallan steals the Police role's configured points (plus any Kallan base points).
  RoundResult evaluateRound({
    required int roundNumber,
    required List<Player> players,
    required Map<String, GameRole> assignments,
    required String? suspectedPlayerId,
    bool timedOut = false,
  }) {
    String policeId = '';
    String kallanId = '';
    GameRole? policeRole;

    for (final entry in assignments.entries) {
      if (entry.value.mandatoryType == MandatoryRoleType.police) {
        policeId = entry.key;
        policeRole = entry.value;
      } else if (entry.value.mandatoryType == MandatoryRoleType.kallan) {
        kallanId = entry.key;
      }
    }

    final isCorrect =
        !timedOut && suspectedPlayerId != null && suspectedPlayerId == kallanId;

    final roundScores = <String, int>{};
    for (final player in players) {
      final role = assignments[player.id];
      if (role == null) {
        roundScores[player.id] = 0;
        continue;
      }

      if (role.mandatoryType == MandatoryRoleType.police) {
        roundScores[player.id] = isCorrect ? role.points : 0;
      } else if (role.mandatoryType == MandatoryRoleType.kallan) {
        final stolenPoints = policeRole?.points ?? 500;
        roundScores[player.id] = isCorrect ? role.points : role.points + stolenPoints;
      } else {
        roundScores[player.id] = role.points;
      }
    }

    return RoundResult(
      roundNumber: roundNumber,
      policePlayerId: policeId,
      kallanPlayerId: kallanId,
      suspectedPlayerId: suspectedPlayerId,
      isPoliceCorrect: isCorrect,
      timedOut: timedOut,
      revealedRoles: Map<String, GameRole>.from(assignments),
      roundScores: roundScores,
    );
  }

  List<Player> applyScores(List<Player> players, RoundResult result) {
    return players.map((player) {
      final gained = result.roundScores[player.id] ?? 0;
      return player.copyWith(
        totalScore: player.totalScore + gained,
        lastRoundScore: gained,
      );
    }).toList();
  }
}
