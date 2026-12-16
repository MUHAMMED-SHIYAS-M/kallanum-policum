import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kallanum_policum/game/game_engine.dart';
import 'package:kallanum_policum/models/game_role.dart';
import 'package:kallanum_policum/models/game_room.dart';
import 'package:kallanum_policum/models/player.dart';
import 'package:kallanum_policum/networking/client.dart';
import 'package:kallanum_policum/networking/host_server.dart';

void main() {
  test('HostServer and GameClient exchange private roles over TCP sockets',
      () async {
    late GameEngine engine;
    late HostServer server;

    server = HostServer(
      onJoinRequest: (playerId, playerName, code, reply) {
        if (code != '9999') {
          reply(accepted: false, reason: 'Bad code');
          return;
        }
        reply(accepted: true);
        engine.addPlayer(Player(id: playerId, name: playerName));
      },
      onPlayerViewedRole: (playerId) => engine.markPlayerViewedRole(playerId),
      onPoliceGuess: (playerId, suspectedId) => engine.submitPoliceGuess(
        actingPlayerId: playerId,
        suspectedPlayerId: suspectedId,
      ),
    );

    final port = await server.start(port: 0);

    engine = GameEngine(
      initialRoom: GameRoom(
        roomCode: '9999',
        roomName: 'TCP Room',
        hostIp: '127.0.0.1',
        port: port,
        players: [const Player(id: 'host', name: 'Host', isHost: true)],
        roles: GameRole.defaultMandatoryRoles(),
      ),
      onStateChanged: (room, assignments) {
        server.broadcastRoomState(room, assignments);
      },
    );

    final client1Role = Completer<GameRole?>();
    final client1StateUpdates = <GameRoom>[];
    final client1 = GameClient(
      onRoomState: (room, role) {
        client1StateUpdates.add(room);
        if (room.phase == GamePhase.roleReveal && !client1Role.isCompleted) {
          client1Role.complete(role);
        }
      },
    );
    final client2 = GameClient();
    final client3 = GameClient();

    expect(
      await client1.connect(
        hostIp: '127.0.0.1',
        port: port,
        playerId: 'c1',
        playerName: 'Client 1',
        roomCode: '9999',
      ),
      isTrue,
      reason: client1.lastError,
    );
    expect(
      await client2.connect(
        hostIp: '127.0.0.1',
        port: port,
        playerId: 'c2',
        playerName: 'Client 2',
        roomCode: '9999',
      ),
      isTrue,
      reason: client2.lastError,
    );
    expect(
      await client3.connect(
        hostIp: '127.0.0.1',
        port: port,
        playerId: 'c3',
        playerName: 'Client 3',
        roomCode: '9999',
      ),
      isTrue,
      reason: client3.lastError,
    );

    expect(engine.room.players.length, 4);

    engine.startNextRound();
    final receivedRole = await client1Role.future.timeout(
      const Duration(seconds: 3),
    );
    expect(receivedRole, isNotNull);
    expect(receivedRole!.id, engine.currentAssignments['c1']!.id);

    await client1.disconnect();
    await client2.disconnect();
    await client3.disconnect();
    await server.stop();
    engine.dispose();
  });
}
