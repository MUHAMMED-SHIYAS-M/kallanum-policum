import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../core/constants/app_constants.dart';
import '../models/game_role.dart';
import '../models/game_room.dart';

/// Connected remote client session tracked by the Host TCP server.
class _ClientSession {
  final Socket socket;
  String? playerId;
  StreamSubscription<String>? subscription;

  _ClientSession(this.socket);
}

/// Authoritative TCP server running on the Host Android phone.
class HostServer {
  ServerSocket? _server;
  final Map<Socket, _ClientSession> _sessions = {};

  final void Function(String playerId, String playerName, String roomCode,
      void Function({required bool accepted, String? reason}) reply)? onJoinRequest;
  final void Function(String playerId)? onPlayerViewedRole;
  final void Function(String playerId, String suspectedPlayerId)? onPoliceGuess;
  final void Function(String playerId)? onPlayerDisconnected;

  HostServer({
    this.onJoinRequest,
    this.onPlayerViewedRole,
    this.onPoliceGuess,
    this.onPlayerDisconnected,
  });

  bool get isRunning => _server != null;
  int get boundPort => _server?.port ?? AppConstants.tcpPort;

  Future<int> start({int port = AppConstants.tcpPort}) async {
    await stop();
    try {
      _server = await ServerSocket.bind(
        InternetAddress.anyIPv4,
        port,
        shared: port != 0,
      );
    } catch (_) {
      // Fallback to OS-assigned port if default port is busy.
      _server = await ServerSocket.bind(InternetAddress.anyIPv4, 0);
    }

    _server!.listen(
      _handleIncomingConnection,
      onError: (_) {},
    );
    return _server!.port;
  }

  void _handleIncomingConnection(Socket socket) {
    try {
      socket.setOption(SocketOption.tcpNoDelay, true);
    } catch (_) {}
    // Prevent unhandled async SocketException when writing to a closing socket.
    socket.done.catchError((_) {});

    final session = _ClientSession(socket);
    _sessions[socket] = session;

    session.subscription = utf8.decoder
        .bind(socket)
        .transform(const LineSplitter())
        .listen(
          (line) => _handleMessage(session, line),
          onError: (_) => _closeSession(session),
          onDone: () => _closeSession(session),
          cancelOnError: true,
        );
  }

  void _handleMessage(_ClientSession session, String rawLine) {
    if (rawLine.trim().isEmpty) return;
    try {
      final msg = jsonDecode(rawLine) as Map<String, dynamic>;
      final type = msg['type'] as String?;

      switch (type) {
        case 'join':
          final playerId = msg['playerId'] as String? ?? '';
          final playerName = msg['playerName'] as String? ?? 'Player';
          final roomCode = msg['roomCode'] as String? ?? '';
          if (playerId.isEmpty) return;

          onJoinRequest?.call(
            playerId,
            playerName,
            roomCode,
            ({required bool accepted, String? reason}) {
              if (accepted) {
                session.playerId = playerId;
                _sendToSession(session, {
                  'type': 'join_ack',
                  'accepted': true,
                  'playerId': playerId,
                });
              } else {
                _sendToSession(session, {
                  'type': 'join_ack',
                  'accepted': false,
                  'reason': reason ?? 'Rejected by host',
                });
                _closeSession(session);
              }
            },
          );
          break;

        case 'viewed_role':
          final playerId = session.playerId ?? (msg['playerId'] as String?);
          if (playerId != null) {
            onPlayerViewedRole?.call(playerId);
          }
          break;

        case 'police_guess':
          final playerId = session.playerId ?? (msg['playerId'] as String?);
          final suspectedId = msg['suspectedPlayerId'] as String?;
          if (playerId != null && suspectedId != null) {
            onPoliceGuess?.call(playerId, suspectedId);
          }
          break;

        case 'leave':
          _closeSession(session);
          break;

        case 'ping':
          _sendToSession(session, {'type': 'pong'});
          break;
      }
    } catch (_) {}
  }

  /// Broadcasts public room state plus each player's own private role only.
  void broadcastRoomState(
    GameRoom room,
    Map<String, GameRole> currentAssignments,
  ) {
    final baseRoomJson = room.toJson();
    for (final session in _sessions.values.toList()) {
      final pid = session.playerId;
      if (pid == null) continue;
      final myRole = currentAssignments[pid];
      _sendToSession(session, {
        'type': 'room_state',
        'room': baseRoomJson,
        if (myRole != null) 'yourRole': myRole.toJson(),
      });
    }
  }

  void broadcastRoomClosed({String reason = 'Host closed the room'}) {
    for (final session in _sessions.values.toList()) {
      _sendToSession(session, {
        'type': 'room_closed',
        'reason': reason,
      });
    }
  }

  void _sendToSession(_ClientSession session, Map<String, dynamic> payload) {
    try {
      session.socket.write('${jsonEncode(payload)}\n');
    } catch (_) {
      _closeSession(session);
    }
  }

  void _closeSession(_ClientSession session) {
    final removed = _sessions.remove(session.socket);
    if (removed == null) return;
    session.subscription?.cancel();
    try {
      session.socket.destroy();
    } catch (_) {}
    final pid = session.playerId;
    if (pid != null) {
      onPlayerDisconnected?.call(pid);
    }
  }

  Future<void> stop() async {
    broadcastRoomClosed();
    for (final session in _sessions.values.toList()) {
      await session.subscription?.cancel();
      try {
        session.socket.destroy();
      } catch (_) {}
    }
    _sessions.clear();
    await _server?.close();
    _server = null;
  }
}
