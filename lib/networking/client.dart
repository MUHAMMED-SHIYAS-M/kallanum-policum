import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../core/constants/app_constants.dart';
import '../models/game_role.dart';
import '../models/game_room.dart';

/// TCP client used by non-host players to connect to the Host phone.
class GameClient {
  Socket? _socket;
  StreamSubscription<String>? _subscription;
  Timer? _heartbeatTimer;
  Completer<bool>? _joinCompleter;
  String? _joinError;
  late final String _sessionToken = _generateSessionToken();

  final void Function(GameRoom room, GameRole? myRole)? onRoomState;
  final void Function(String reason)? onDisconnected;

  GameClient({
    this.onRoomState,
    this.onDisconnected,
  });

  bool get isConnected => _socket != null;
  String? get lastError => _joinError;

  static String _generateSessionToken() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64UrlEncode(bytes);
  }

  Future<bool> connect({
    required String hostIp,
    required int port,
    required String playerId,
    required String playerName,
    required String roomCode,
    Duration timeout = const Duration(seconds: 6),
  }) async {
    await disconnect(notify: false);
    _joinError = null;

    try {
      final socket = await Socket.connect(hostIp, port, timeout: timeout);
      socket.setOption(SocketOption.tcpNoDelay, true);
      // Prevent unhandled async SocketException when peer closes mid-write.
      socket.done.catchError((_) {});
      _socket = socket;
      _joinCompleter = Completer<bool>();

      _subscription = utf8.decoder
          .bind(socket)
          .transform(const LineSplitter())
          .listen(
            _handleLine,
            onError: (_) => _handleDisconnect('Connection lost'),
            onDone: () => _handleDisconnect('Host disconnected'),
            cancelOnError: true,
          );

      _send({
        'type': 'join',
        'playerId': playerId,
        'playerName': playerName,
        'roomCode': roomCode,
        'authToken': _sessionToken,
      });

      _heartbeatTimer = Timer.periodic(AppConstants.heartbeatInterval, (_) {
        _send({'type': 'ping'});
      });

      final joined = await _joinCompleter!.future.timeout(
        timeout,
        onTimeout: () {
          _joinError = 'Timed out waiting for host response';
          return false;
        },
      );

      if (!joined) {
        await disconnect(notify: false);
      }
      return joined;
    } catch (e) {
      _joinError = e.toString();
      await disconnect(notify: false);
      return false;
    }
  }

  void sendViewedRole(String playerId) {
    _send({
      'type': 'viewed_role',
      'playerId': playerId,
    });
  }

  void sendPoliceGuess({
    required String playerId,
    required String suspectedPlayerId,
  }) {
    _send({
      'type': 'police_guess',
      'playerId': playerId,
      'suspectedPlayerId': suspectedPlayerId,
    });
  }

  void _handleLine(String rawLine) {
    if (rawLine.trim().isEmpty) return;
    try {
      final msg = jsonDecode(rawLine) as Map<String, dynamic>;
      final type = msg['type'] as String?;

      switch (type) {
        case 'join_ack':
          final accepted = msg['accepted'] as bool? ?? false;
          if (!accepted) {
            _joinError = msg['reason'] as String? ?? 'Join rejected';
          }
          if (_joinCompleter != null && !_joinCompleter!.isCompleted) {
            _joinCompleter!.complete(accepted);
          }
          break;

        case 'room_state':
          final roomMap = msg['room'] as Map<String, dynamic>?;
          if (roomMap == null) return;
          final room = GameRoom.fromJson(roomMap);
          final roleMap = msg['yourRole'] as Map<String, dynamic>?;
          final myRole = roleMap != null ? GameRole.fromJson(roleMap) : null;
          onRoomState?.call(room, myRole);
          break;

        case 'room_closed':
          final reason = msg['reason'] as String? ?? 'Host closed the room';
          _handleDisconnect(reason);
          break;
      }
    } catch (_) {}
  }

  void _send(Map<String, dynamic> payload) {
    try {
      _socket?.write('${jsonEncode(payload)}\n');
    } catch (_) {}
  }

  void _handleDisconnect(String reason) {
    if (_joinCompleter != null && !_joinCompleter!.isCompleted) {
      _joinError ??= reason;
      _joinCompleter!.complete(false);
    }
    disconnect(notify: true, reason: reason);
  }

  Future<void> disconnect({
    bool notify = false,
    String reason = 'Disconnected',
  }) async {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;

    if (_socket != null && !notify) {
      _send({'type': 'leave'});
    }

    await _subscription?.cancel();
    _subscription = null;
    try {
      _socket?.destroy();
    } catch (_) {}
    _socket = null;

    if (notify) {
      onDisconnected?.call(reason);
    }
  }
}
