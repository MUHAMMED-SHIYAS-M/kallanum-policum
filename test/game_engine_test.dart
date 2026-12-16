import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kallanum_policum/game/game_engine.dart';
import 'package:kallanum_policum/game/role_manager.dart';
import 'package:kallanum_policum/game/score_manager.dart';
import 'package:kallanum_policum/models/game_role.dart';
import 'package:kallanum_policum/models/game_room.dart';
import 'package:kallanum_policum/models/player.dart';

List<Player> _makePlayers(int count) {
  return List.generate(
    count,
    (i) => Player(
      id: 'p$i',
      name: 'Player $i',
      isHost: i == 0,
    ),
  );
}

void main() {
  group('RoleManager', () {
    test('rejects fewer than 4 players', () {
      final manager = RoleManager(random: Random(1));
      final validation = manager.validateSetup(
        playerCount: 3,
        roles: GameRole.defaultMandatoryRoles(),
        allowDuplicateCustomRoles: false,
      );
      expect(validation.isValid, isFalse);
    });

    test('distributes 4 mandatory roles for 4 players without duplicates', () {
      final manager = RoleManager(random: Random(42));
      final players = _makePlayers(4);
      final assignments = manager.distributeRoles(
        players: players,
        roles: GameRole.defaultMandatoryRoles(),
        allowDuplicateCustomRoles: false,
      );

      expect(assignments.length, 4);
      final types = assignments.values.map((r) => r.mandatoryType).toSet();
      expect(types, {
        MandatoryRoleType.raja,
        MandatoryRoleType.manthri,
        MandatoryRoleType.police,
        MandatoryRoleType.kallan,
      });
    });

    test('requires custom roles for >4 players unless duplicates allowed', () {
      final manager = RoleManager(random: Random(7));
      final roles = GameRole.defaultMandatoryRoles();

      final invalid6 = manager.validateSetup(
        playerCount: 6,
        roles: roles,
        allowDuplicateCustomRoles: false,
      );
      expect(invalid6.isValid, isFalse);
      expect(invalid6.missingCustomCount, 2);

      final with2Custom = [
        ...roles,
        ...GameRole.presetCustomRoles().take(2),
      ];
      final valid6 = manager.validateSetup(
        playerCount: 6,
        roles: with2Custom,
        allowDuplicateCustomRoles: false,
      );
      expect(valid6.isValid, isTrue);

      final assignments = manager.distributeRoles(
        players: _makePlayers(6),
        roles: with2Custom,
        allowDuplicateCustomRoles: false,
      );
      expect(assignments.length, 6);
      expect(assignments.values.map((r) => r.id).toSet().length, 6);
    });

    test('allows duplicate custom roles when explicitly enabled', () {
      final manager = RoleManager(random: Random(9));
      final roles = [
        ...GameRole.defaultMandatoryRoles(),
        GameRole.presetCustomRoles().first,
      ];
      final assignments = manager.distributeRoles(
        players: _makePlayers(7),
        roles: roles,
        allowDuplicateCustomRoles: true,
      );
      expect(assignments.length, 7);
      final mandatoryCount = assignments.values.where((r) => r.isMandatory).length;
      final customCount = assignments.values.where((r) => !r.isMandatory).length;
      expect(mandatoryCount, 4);
      expect(customCount, 3);
    });
  });

  group('ScoreManager & GameEngine', () {
    test('awards Police points on correct guess and steals on wrong guess', () {
      final players = _makePlayers(4);
      final roles = GameRole.defaultMandatoryRoles();
      final engine = GameEngine(
        initialRoom: GameRoom(
          roomCode: '1234',
          roomName: 'Test Room',
          hostIp: '127.0.0.1',
          port: 45454,
          players: players,
          roles: roles,
        ),
        roleManager: RoleManager(random: Random(11)),
        scoreManager: const ScoreManager(),
      );

      engine.startNextRound();
      expect(engine.room.phase, GamePhase.roleReveal);
      expect(engine.room.currentRound, 1);

      for (final p in players) {
        engine.markPlayerViewedRole(p.id);
      }
      expect(engine.room.phase, GamePhase.policeGuessing);

      final policeId = engine.currentAssignments.entries
          .firstWhere((e) => e.value.mandatoryType == MandatoryRoleType.police)
          .key;
      final kallanId = engine.currentAssignments.entries
          .firstWhere((e) => e.value.mandatoryType == MandatoryRoleType.kallan)
          .key;
      final rajaId = engine.currentAssignments.entries
          .firstWhere((e) => e.value.mandatoryType == MandatoryRoleType.raja)
          .key;

      // Correct guess
      final accepted = engine.submitPoliceGuess(
        actingPlayerId: policeId,
        suspectedPlayerId: kallanId,
      );
      expect(accepted, isTrue);
      expect(engine.room.phase, GamePhase.roundResult);
      expect(engine.room.lastRoundResult!.isPoliceCorrect, isTrue);
      expect(engine.room.lastRoundResult!.roundScores[policeId], 500);
      expect(engine.room.lastRoundResult!.roundScores[kallanId], 0);
      expect(engine.room.lastRoundResult!.roundScores[rajaId], 1000);

      // Next round: wrong guess -> Kallan steals Police points (500)
      engine.startNextRound();
      expect(engine.room.currentRound, 2);
      engine.beginPoliceGuessing();

      final policeId2 = engine.currentAssignments.entries
          .firstWhere((e) => e.value.mandatoryType == MandatoryRoleType.police)
          .key;
      final kallanId2 = engine.currentAssignments.entries
          .firstWhere((e) => e.value.mandatoryType == MandatoryRoleType.kallan)
          .key;
      final innocentId = engine.room.players
          .firstWhere((p) => p.id != policeId2 && p.id != kallanId2)
          .id;

      engine.submitPoliceGuess(
        actingPlayerId: policeId2,
        suspectedPlayerId: innocentId,
      );
      expect(engine.room.lastRoundResult!.isPoliceCorrect, isFalse);
      expect(engine.room.lastRoundResult!.roundScores[policeId2], 0);
      expect(engine.room.lastRoundResult!.roundScores[kallanId2], 500);
    });
  });
}
