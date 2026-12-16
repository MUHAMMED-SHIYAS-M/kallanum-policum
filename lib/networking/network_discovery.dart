import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../core/constants/app_constants.dart';
import 'hotspot_manager.dart';

/// Metadata for a discovered offline game room on the local Wi-Fi network.
class DiscoveredRoom {
  final String roomCode;
  final String roomName;
  final String hostName;
  final String hostIp;
  final int port;
  final int playerCount;
  final int maxPlayers;
  final DateTime lastSeen;
  final String source; // 'nsd' or 'udp'

  const DiscoveredRoom({
    required this.roomCode,
    required this.roomName,
    required this.hostName,
    required this.hostIp,
    required this.port,
    required this.playerCount,
    required this.maxPlayers,
    required this.lastSeen,
    required this.source,
  });

  String get uniqueKey => '${hostIp}_$port';
}

/// Combines Android NSD (mDNS) and UDP LAN broadcast discovery for zero-config
/// offline room discovery across Android hotspots.
class NetworkDiscovery {
  final _roomsController = StreamController<List<DiscoveredRoom>>.broadcast();
  final Map<String, DiscoveredRoom> _rooms = {};

  StreamSubscription<Map<String, dynamic>>? _nsdSub;
  RawDatagramSocket? _udpListener;
  RawDatagramSocket? _udpBroadcaster;
  Timer? _broadcastTimer;
  Timer? _cleanupTimer;

  Stream<List<DiscoveredRoom>> get roomsStream => _roomsController.stream;
  List<DiscoveredRoom> get currentRooms => _rooms.values.toList();

  /// Starts advertising a hosted room via Android NSD and UDP broadcast.
  Future<void> startAdvertising({
    required String roomName,
    required String roomCode,
    required String hostName,
    required String hostIp,
    required int port,
    required int playerCount,
    required int maxPlayers,
  }) async {
    await HotspotManager.instance.acquireMulticastLock();
    await HotspotManager.instance.registerNsdService(
      roomName: roomName,
      roomCode: roomCode,
      hostName: hostName,
      port: port,
      playerCount: playerCount,
      maxPlayers: maxPlayers,
    );

    _broadcastTimer?.cancel();
    _udpBroadcaster ??= await _createUdpBroadcaster();

    void sendBeacon() {
      final socket = _udpBroadcaster;
      if (socket == null) return;
      final payload = jsonEncode({
        'app': 'kallanum_policum',
        'roomCode': roomCode,
        'roomName': roomName,
        'hostName': hostName,
        'hostIp': hostIp,
        'port': port,
        'playerCount': playerCount,
        'maxPlayers': maxPlayers,
      });
      final bytes = utf8.encode(payload);

      final targets = <String>{'255.255.255.255'};
      final parts = hostIp.split('.');
      if (parts.length == 4) {
        targets.add('${parts[0]}.${parts[1]}.${parts[2]}.255');
      }

      for (final target in targets) {
        try {
          socket.send(
            bytes,
            InternetAddress(target),
            AppConstants.udpDiscoveryPort,
          );
        } catch (_) {}
      }
    }

    sendBeacon();
    _broadcastTimer = Timer.periodic(
      AppConstants.discoveryInterval,
      (_) => sendBeacon(),
    );
  }

  Future<void> updateAdvertisement({
    required String roomName,
    required String roomCode,
    required String hostName,
    required String hostIp,
    required int port,
    required int playerCount,
    required int maxPlayers,
  }) async {
    await startAdvertising(
      roomName: roomName,
      roomCode: roomCode,
      hostName: hostName,
      hostIp: hostIp,
      port: port,
      playerCount: playerCount,
      maxPlayers: maxPlayers,
    );
  }

  Future<void> stopAdvertising() async {
    _broadcastTimer?.cancel();
    _broadcastTimer = null;
    _udpBroadcaster?.close();
    _udpBroadcaster = null;
    await HotspotManager.instance.unregisterNsdService();
    await HotspotManager.instance.releaseMulticastLock();
  }

  /// Starts discovering hosted rooms via Android NSD and UDP broadcast.
  Future<void> startDiscovery() async {
    await stopDiscovery();
    _rooms.clear();
    _emitRooms();

    await HotspotManager.instance.acquireMulticastLock();
    await HotspotManager.instance.startNsdDiscovery();

    _nsdSub = HotspotManager.instance.nsdEvents.listen((event) {
      final type = event['type'] as String?;
      if (type == 'found') {
        final host = event['host'] as String? ?? '';
        final port = (event['port'] as num?)?.toInt() ?? AppConstants.tcpPort;
        if (host.isEmpty) return;
        final room = DiscoveredRoom(
          roomCode: event['roomCode'] as String? ?? '',
          roomName: event['roomName'] as String? ?? 'Kallanum Policum',
          hostName: event['hostName'] as String? ?? 'Host',
          hostIp: host,
          port: port,
          playerCount: (event['playerCount'] as num?)?.toInt() ?? 1,
          maxPlayers: (event['maxPlayers'] as num?)?.toInt() ?? 10,
          lastSeen: DateTime.now(),
          source: 'nsd',
        );
        _rooms[room.uniqueKey] = room;
        _emitRooms();
      } else if (type == 'lost') {
        final serviceName = event['serviceName'] as String? ?? '';
        _rooms.removeWhere(
          (_, r) => serviceName.contains(r.roomCode) && r.source == 'nsd',
        );
        _emitRooms();
      }
    });

    try {
      _udpListener = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        AppConstants.udpDiscoveryPort,
        reuseAddress: true,
        reusePort: true,
      );
      _udpListener?.broadcastEnabled = true;
      _udpListener?.listen((event) {
        if (event != RawSocketEvent.read) return;
        final datagram = _udpListener?.receive();
        if (datagram == null) return;
        try {
          final json = jsonDecode(utf8.decode(datagram.data))
              as Map<String, dynamic>;
          if (json['app'] != 'kallanum_policum') return;
          // Trust the actual UDP packet source IP rather than self-reported JSON.
          final effectiveIp = datagram.address.address;
          final rawPort = (json['port'] as num?)?.toInt() ?? AppConstants.tcpPort;
          if (rawPort <= 0 || rawPort > 65535) return;
          String clampStr(Object? val, String fallback, int max) {
            final s = (val as String? ?? fallback)
                .replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '')
                .trim();
            if (s.isEmpty) return fallback;
            return s.length > max ? s.substring(0, max) : s;
          }

          final room = DiscoveredRoom(
            roomCode: clampStr(json['roomCode'], '', 12),
            roomName: clampStr(json['roomName'], 'Kallanum Policum', 40),
            hostName: clampStr(json['hostName'], 'Host', 28),
            hostIp: effectiveIp,
            port: rawPort,
            playerCount:
                ((json['playerCount'] as num?)?.toInt() ?? 1).clamp(1, 50),
            maxPlayers:
                ((json['maxPlayers'] as num?)?.toInt() ?? 10).clamp(4, 50),
            lastSeen: DateTime.now(),
            source: 'udp',
          );
          _rooms[room.uniqueKey] = room;
          _emitRooms();
        } catch (_) {}
      });
    } catch (_) {}

    _cleanupTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      final now = DateTime.now();
      final before = _rooms.length;
      _rooms.removeWhere(
        (_, r) => now.difference(r.lastSeen) > AppConstants.roomStaleThreshold,
      );
      if (_rooms.length != before) {
        _emitRooms();
      }
    });
  }

  Future<void> stopDiscovery() async {
    _cleanupTimer?.cancel();
    _cleanupTimer = null;
    await _nsdSub?.cancel();
    _nsdSub = null;
    _udpListener?.close();
    _udpListener = null;
    await HotspotManager.instance.stopNsdDiscovery();
    await HotspotManager.instance.releaseMulticastLock();
  }

  Future<RawDatagramSocket?> _createUdpBroadcaster() async {
    try {
      final socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      socket.broadcastEnabled = true;
      return socket;
    } catch (_) {
      return null;
    }
  }

  void _emitRooms() {
    if (!_roomsController.isClosed) {
      _roomsController.add(_rooms.values.toList());
    }
  }

  Future<void> dispose() async {
    await stopAdvertising();
    await stopDiscovery();
    await _roomsController.close();
  }
}
