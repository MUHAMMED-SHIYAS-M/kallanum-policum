import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kallanum_policum/core/utils/app_updater.dart';
import 'package:kallanum_policum/game/game_engine.dart';
import 'package:kallanum_policum/models/game_role.dart';
import 'package:kallanum_policum/models/game_room.dart';
import 'package:kallanum_policum/models/player.dart';
import 'package:kallanum_policum/networking/client.dart';
import 'package:kallanum_policum/networking/host_server.dart';

void main() {
  group('Security regression tests', () {
    test('AppUpdater allows only HTTPS GitHub asset URLs', () {
      expect(
        AppUpdater.isAllowedGithubAssetUrl(
          'https://github.com/MUHAMMED-SHIYAS-M/kallanum-policum/releases/download/v1.0.1/app.apk',
        ),
        isTrue,
      );
      expect(
        AppUpdater.isAllowedGithubAssetUrl(
          'https://objects.githubusercontent.com/github-production-release-asset/123/app.apk',
        ),
        isTrue,
      );
      expect(
        AppUpdater.isAllowedGithubAssetUrl(
          'http://github.com/MUHAMMED-SHIYAS-M/kallanum-policum/releases/download/v1.0.1/app.apk',
        ),
        isFalse,
      );
      expect(
        AppUpdater.isAllowedGithubAssetUrl('https://evil.example.com/app.apk'),
        isFalse,
      );
    });

    test('GameEngine rejects invalid suspectedPlayerId', () {
      final players = [
        const Player(id: 'p1', name: 'P1', isHost: true),
        const Player(id: 'p2', name: 'P2'),
        const Player(id: 'p3', name: 'P3'),
        const Player(id: 'p4', name: 'P4'),
      ];
      final engine = GameEngine(
        initialRoom: GameRoom(
          roomCode: '1234',
          roomName: 'Sec Room',
          hostIp: '127.0.0.1',
          port: 45454,
          players: players,
          roles: GameRole.defaultMandatoryRoles(),
        ),
      );

      engine.startNextRound();
      engine.beginPoliceGuessing();

      final policeId = engine.currentAssignments.entries
          .firstWhere((e) => e.value.mandatoryType == MandatoryRoleType.police)
          .key;

      expect(
        engine.submitPoliceGuess(
          actingPlayerId: policeId,
          suspectedPlayerId: 'non_existent_player',
        ),
        isFalse,
      );
      expect(engine.room.phase, GamePhase.policeGuessing);
      engine.dispose();
    });

    test('HostServer blocks playerId spoofing and unauthenticated actions',
        () async {
      bool unauthActionTriggered = false;
      final server = HostServer(
        onJoinRequest: (playerId, playerName, code, reply) {
          if (code != '4321') {
            reply(accepted: false, reason: 'Bad room code');
            return;
          }
          reply(accepted: true);
        },
        onPoliceGuess: (_, _) {
          unauthActionTriggered = true;
        },
      );

      final port = await server.start(port: 0);

      // Legitimate client joins as c1
      final legit = GameClient();
      expect(
        await legit.connect(
          hostIp: '127.0.0.1',
          port: port,
          playerId: 'c1',
          playerName: 'Legit',
          roomCode: '4321',
        ),
        isTrue,
      );

      // Attacker tries to claim c1 with a different authToken -> rejected
      final attacker = GameClient();
      expect(
        await attacker.connect(
          hostIp: '127.0.0.1',
          port: port,
          playerId: 'c1',
          playerName: 'Attacker',
          roomCode: '4321',
        ),
        isFalse,
      );

      // Unauthenticated raw socket tries to send police_guess without joining
      final rawSocket = await Socket.connect('127.0.0.1', port);
      rawSocket.done.catchError((_) {});
      rawSocket.write(
        '${jsonEncode({'type': 'police_guess', 'playerId': 'c1', 'suspectedPlayerId': 'c2'})}\n',
      );
      await rawSocket.flush();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(unauthActionTriggered, isFalse);

      rawSocket.destroy();
      await legit.disconnect();
      await server.stop();
    });
  });
}
