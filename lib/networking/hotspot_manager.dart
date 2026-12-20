import 'package:flutter/services.dart';

/// Status returned from the native Android HotspotBridge.
class HotspotStatus {
  final bool supported;
  final bool isActive;
  final String? ssid;
  final String? passphrase;
  final String? ipAddress;
  final bool wifiEnabled;
  final String? errorCode;
  final String? message;

  const HotspotStatus({
    this.supported = false,
    this.isActive = false,
    this.ssid,
    this.passphrase,
    this.ipAddress,
    this.wifiEnabled = false,
    this.errorCode,
    this.message,
  });

  factory HotspotStatus.fromMap(Map<Object?, Object?>? map) {
    if (map == null) return const HotspotStatus();
    return HotspotStatus(
      supported: map['supported'] as bool? ?? false,
      isActive: map['isActive'] as bool? ?? false,
      ssid: map['ssid'] as String?,
      passphrase: map['passphrase'] as String?,
      ipAddress: map['ipAddress'] as String?,
      wifiEnabled: map['wifiEnabled'] as bool? ?? false,
      errorCode: map['errorCode'] as String?,
      message: map['message'] as String?,
    );
  }
}

/// Dart interface to Android's HotspotBridge Kotlin platform channel.
class HotspotManager {
  HotspotManager._();
  static final HotspotManager instance = HotspotManager._();

  static const MethodChannel _channel =
      MethodChannel('com.kallanumpolicum/hotspot');
  static const EventChannel _nsdEventChannel =
      EventChannel('com.kallanumpolicum/nsd_events');

  Stream<Map<String, dynamic>>? _nsdStream;

  Future<bool> requestPermissions() async {
    try {
      final result = await _channel.invokeMethod<bool>('requestPermissions');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> hasPermissions() async {
    try {
      final result = await _channel.invokeMethod<bool>('hasPermissions');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<HotspotStatus> startLocalOnlyHotspot() async {
    try {
      await requestPermissions();
      final map =
          await _channel.invokeMethod<Map<Object?, Object?>>('startLocalOnlyHotspot');
      return HotspotStatus.fromMap(map);
    } on PlatformException catch (e) {
      return HotspotStatus(
        supported: true,
        isActive: false,
        errorCode: e.code,
        message: e.message,
      );
    } catch (e) {
      return HotspotStatus(
        supported: false,
        isActive: false,
        message: e.toString(),
      );
    }
  }

  Future<void> stopLocalOnlyHotspot() async {
    try {
      await _channel.invokeMethod<void>('stopLocalOnlyHotspot');
    } catch (_) {}
  }

  Future<HotspotStatus> getHotspotStatus() async {
    try {
      final map =
          await _channel.invokeMethod<Map<Object?, Object?>>('getHotspotStatus');
      return HotspotStatus.fromMap(map);
    } catch (_) {
      return const HotspotStatus();
    }
  }

  Future<String?> getLocalIpAddress() async {
    try {
      return await _channel.invokeMethod<String>('getLocalIpAddress');
    } catch (_) {
      return null;
    }
  }

  Future<void> openHotspotSettings() async {
    try {
      await _channel.invokeMethod<void>('openHotspotSettings');
    } catch (_) {}
  }

  Future<void> openLocationSettings() async {
    try {
      await _channel.invokeMethod<void>('openLocationSettings');
    } catch (_) {}
  }

  Future<void> openAppSettings() async {
    try {
      await _channel.invokeMethod<void>('openAppSettings');
    } catch (_) {}
  }

  Future<void> acquireMulticastLock() async {
    try {
      await _channel.invokeMethod<void>('acquireMulticastLock');
    } catch (_) {}
  }

  Future<void> releaseMulticastLock() async {
    try {
      await _channel.invokeMethod<void>('releaseMulticastLock');
    } catch (_) {}
  }

  Future<void> registerNsdService({
    required String roomName,
    required String roomCode,
    required String hostName,
    required int port,
    required int playerCount,
    required int maxPlayers,
  }) async {
    try {
      await _channel.invokeMethod<String>('registerNsdService', {
        'roomName': roomName,
        'roomCode': roomCode,
        'hostName': hostName,
        'port': port,
        'playerCount': playerCount,
        'maxPlayers': maxPlayers,
      });
    } catch (_) {}
  }

  Future<void> unregisterNsdService() async {
    try {
      await _channel.invokeMethod<void>('unregisterNsdService');
    } catch (_) {}
  }

  Future<void> startNsdDiscovery() async {
    try {
      await _channel.invokeMethod<void>('startNsdDiscovery');
    } catch (_) {}
  }

  Future<void> stopNsdDiscovery() async {
    try {
      await _channel.invokeMethod<void>('stopNsdDiscovery');
    } catch (_) {}
  }

  Future<Map<String, dynamic>> connectToWifi({
    required String ssid,
    required String passphrase,
  }) async {
    try {
      final res = await _channel.invokeMethod<Map<Object?, Object?>>(
        'connectToWifi',
        {'ssid': ssid, 'passphrase': passphrase},
      );
      if (res == null) return {'connected': false};
      return res.map((k, v) => MapEntry(k.toString(), v));
    } catch (e) {
      return {'connected': false, 'message': e.toString()};
    }
  }

  Future<void> disconnectWifi() async {
    try {
      await _channel.invokeMethod<void>('disconnectWifi');
    } catch (_) {}
  }

  Stream<Map<String, dynamic>> get nsdEvents {
    _nsdStream ??= _nsdEventChannel.receiveBroadcastStream().map((event) {
      if (event is Map) {
        return event.map((k, v) => MapEntry(k.toString(), v));
      }
      return <String, dynamic>{};
    });
    return _nsdStream!;
  }
}
