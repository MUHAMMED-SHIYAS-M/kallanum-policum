import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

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

/// Authoritative TCP server running on the Host Android phone with
/// session token binding, bounded frame decoding, and strict auth checks.
class HostServer {
  static const int maxConcurrentConnections = 32;
  static const int maxLineBytes = 16384;

  ServerSocket? _server;
  final Map<Socket, _ClientSession> _sessions = {};
  final Map<String, String> _playerTokens = {};

  final void Function(
    String playerId,
    String playerName,
    String roomCode,
    void Function({required bool accepted, String? reason}) reply,
  )? onJoinRequest;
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
    if (_sessions.length >= maxConcurrentConnections) {
      try {
        socket.destroy();
      } catch (_) {}
      return;
    }

    try {
      socket.setOption(SocketOption.tcpNoDelay, true);
    } catch (_) {}
    // Prevent unhandled async SocketException when writing to a closing socket.
    socket.done.catchError((_) {});

    final session = _ClientSession(socket);
    _sessions[socket] = session;

    session.subscription = socket
        .transform(_boundedLineTransformer())
        .listen(
          (line) => _handleMessage(session, line),
          onError: (_) => _closeSession(session),
          onDone: () => _closeSession(session),
          cancelOnError: true,
        );
  }

  StreamTransformer<Uint8List, String> _boundedLineTransformer() {
    final buffer = <int>[];
    return StreamTransformer<Uint8List, String>.fromHandlers(
      handleData: (chunk, sink) {
        for (final byte in chunk) {
          if (byte == 0x0A) {
            try {
              sink.add(utf8.decode(buffer, allowMalformed: false));
            } catch (e, st) {
              sink.addError(e, st);
              return;
            }
            buffer.clear();
          } else if (byte != 0x0D) {
            buffer.add(byte);
            if (buffer.length > maxLineBytes) {
              sink.addError(
                const FormatException('Incoming message exceeds max size'),
              );
              return;
            }
          }
        }
      },
      handleDone: (sink) {
        if (buffer.isNotEmpty) {
          try {
            sink.add(utf8.decode(buffer, allowMalformed: false));
          } catch (_) {}
          buffer.clear();
        }
        sink.close();
      },
    );
  }

  String _sanitizePlayerName(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '').trim();
    if (cleaned.isEmpty) return 'Player';
    return cleaned.length > 28 ? cleaned.substring(0, 28) : cleaned;
  }

  void _handleMessage(_ClientSession session, String rawLine) {
    if (rawLine.trim().isEmpty) return;
    try {
      final decoded = jsonDecode(rawLine);
      if (decoded is! Map<String, dynamic>) return;
      final type = decoded['type'] as String?;

      switch (type) {
        case 'join':
          // Reject duplicate join attempts on an already-authenticated socket.
          if (session.playerId != null) return;

          final playerId = (decoded['playerId'] as String? ?? '').trim();
          final playerName =
              _sanitizePlayerName(decoded['playerName'] as String? ?? '');
          final roomCode = (decoded['roomCode'] as String? ?? '').trim();
          final authToken = (decoded['authToken'] as String? ?? '').trim();

          if (playerId.isEmpty || playerId.length > 64 || authToken.length < 16) {
            _sendToSession(session, {
              'type': 'join_ack',
              'accepted': false,
              'reason': 'Invalid client credentials',
            });
            _closeSession(session);
            return;
          }

          final boundToken = _playerTokens[playerId];
          if (boundToken != null && boundToken != authToken) {
            _sendToSession(session, {
              'type': 'join_ack',
              'accepted': false,
              'reason': 'Player session already claimed',
            });
            _closeSession(session);
            return;
          }

          onJoinRequest?.call(
            playerId,
            playerName,
            roomCode,
            ({required bool accepted, String? reason}) {
              if (accepted) {
                _playerTokens[playerId] = authToken;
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
          final playerId = session.playerId;
          if (playerId == null) return;
          onPlayerViewedRole?.call(playerId);
          break;

        case 'police_guess':
          final playerId = session.playerId;
          if (playerId == null) return;
          final suspectedId = decoded['suspectedPlayerId'] as String?;
          if (suspectedId != null && suspectedId.isNotEmpty) {
            onPoliceGuess?.call(playerId, suspectedId);
          }
          break;

        case 'leave':
          _closeSession(session);
          break;

        case 'ping':
          if (session.playerId != null) {
            _sendToSession(session, {'type': 'pong'});
          }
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
      try {
        session.socket.destroy();
      } catch (_) {}
      await session.subscription?.cancel();
    }
    _sessions.clear();
    _playerTokens.clear();
    await _server?.close();
    _server = null;
  }
}
