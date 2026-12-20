import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_constants.dart';
import '../core/utils/app_strings.dart';
import '../core/utils/local_storage.dart';
import '../core/utils/sound_manager.dart';
import '../models/game_role.dart';
import '../models/game_room.dart';
import '../models/player.dart';
import '../networking/client.dart';
import '../networking/host_server.dart';
import '../networking/hotspot_manager.dart';
import '../networking/network_discovery.dart';
import 'game_engine.dart';

/// App-wide user preferences (language, player name, sound toggle).
class AppPreferencesState {
  final AppLanguage language;
  final String playerName;
  final bool soundEnabled;
  final String localPlayerId;
  final bool initialized;

  const AppPreferencesState({
    this.language = AppLanguage.ml,
    this.playerName = '',
    this.soundEnabled = true,
    this.localPlayerId = '',
    this.initialized = false,
  });

  AppPreferencesState copyWith({
    AppLanguage? language,
    String? playerName,
    bool? soundEnabled,
    String? localPlayerId,
    bool? initialized,
  }) {
    return AppPreferencesState(
      language: language ?? this.language,
      playerName: playerName ?? this.playerName,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      localPlayerId: localPlayerId ?? this.localPlayerId,
      initialized: initialized ?? this.initialized,
    );
  }
}

class AppPreferencesNotifier extends StateNotifier<AppPreferencesState> {
  AppPreferencesNotifier() : super(const AppPreferencesState()) {
    _load();
  }

  Future<void> _load() async {
    final lang = await LocalStorage.instance.loadLanguage();
    final name = await LocalStorage.instance.loadPlayerName();
    final sound = await LocalStorage.instance.loadSoundEnabled();
    SoundManager.instance.enabled = sound;

    final random = Random.secure();
    final id =
        'p_${DateTime.now().millisecondsSinceEpoch}_${random.nextInt(9999)}';

    state = AppPreferencesState(
      language: lang,
      playerName: name,
      soundEnabled: sound,
      localPlayerId: id,
      initialized: true,
    );
  }

  Future<void> setLanguage(AppLanguage lang) async {
    state = state.copyWith(language: lang);
    await LocalStorage.instance.saveLanguage(lang);
  }

  Future<void> toggleLanguage() async {
    final next =
        state.language == AppLanguage.ml ? AppLanguage.en : AppLanguage.ml;
    await setLanguage(next);
  }

  Future<void> setPlayerName(String name) async {
    final trimmed = name.trim();
    state = state.copyWith(playerName: trimmed);
    await LocalStorage.instance.savePlayerName(trimmed);
  }

  Future<void> toggleSound() async {
    final next = !state.soundEnabled;
    SoundManager.instance.enabled = next;
    state = state.copyWith(soundEnabled: next);
    await LocalStorage.instance.saveSoundEnabled(next);
  }
}

final appPreferencesProvider =
    StateNotifierProvider<AppPreferencesNotifier, AppPreferencesState>(
  (ref) => AppPreferencesNotifier(),
);

/// Active multiplayer room session state (either Host or Client).
class GameSessionState {
  final bool isHost;
  final bool isInRoom;
  final GameRoom? room;
  final GameRole? myRole;
  final HotspotStatus hotspotStatus;
  final List<DiscoveredRoom> discoveredRooms;
  final bool isScanning;
  final String? connectionError;
  final bool isConnecting;
  final bool matchSavedToHistory;

  const GameSessionState({
    this.isHost = false,
    this.isInRoom = false,
    this.room,
    this.myRole,
    this.hotspotStatus = const HotspotStatus(),
    this.discoveredRooms = const [],
    this.isScanning = false,
    this.connectionError,
    this.isConnecting = false,
    this.matchSavedToHistory = false,
  });

  GameSessionState copyWith({
    bool? isHost,
    bool? isInRoom,
    GameRoom? room,
    bool clearRoom = false,
    GameRole? myRole,
    bool clearMyRole = false,
    HotspotStatus? hotspotStatus,
    List<DiscoveredRoom>? discoveredRooms,
    bool? isScanning,
    String? connectionError,
    bool clearError = false,
    bool? isConnecting,
    bool? matchSavedToHistory,
  }) {
    return GameSessionState(
      isHost: isHost ?? this.isHost,
      isInRoom: isInRoom ?? this.isInRoom,
      room: clearRoom ? null : (room ?? this.room),
      myRole: clearMyRole ? null : (myRole ?? this.myRole),
      hotspotStatus: hotspotStatus ?? this.hotspotStatus,
      discoveredRooms: discoveredRooms ?? this.discoveredRooms,
      isScanning: isScanning ?? this.isScanning,
      connectionError:
          clearError ? null : (connectionError ?? this.connectionError),
      isConnecting: isConnecting ?? this.isConnecting,
      matchSavedToHistory: matchSavedToHistory ?? this.matchSavedToHistory,
    );
  }
}

class GameSessionNotifier extends StateNotifier<GameSessionState> {
  GameSessionNotifier(this._ref) : super(const GameSessionState());

  final Ref _ref;
  GameEngine? _engine;
  HostServer? _hostServer;
  GameClient? _client;
  final NetworkDiscovery _discovery = NetworkDiscovery();
  StreamSubscription<List<DiscoveredRoom>>? _discoverySub;

  String get _localPlayerId => _ref.read(appPreferencesProvider).localPlayerId;
  String get _localPlayerName {
    final name = _ref.read(appPreferencesProvider).playerName.trim();
    return name.isEmpty ? 'Player' : name;
  }

  Future<HotspotStatus> startLocalOnlyHotspot() async {
    final status = await HotspotManager.instance.startLocalOnlyHotspot();
    state = state.copyWith(hotspotStatus: status);
    return status;
  }

  Future<void> refreshHotspotStatus() async {
    final status = await HotspotManager.instance.getHotspotStatus();
    state = state.copyWith(hotspotStatus: status);
  }

  Future<void> stopLocalOnlyHotspot() async {
    await HotspotManager.instance.stopLocalOnlyHotspot();
    await refreshHotspotStatus();
  }

  Future<void> openPhoneHotspotSettings() async {
    await HotspotManager.instance.openHotspotSettings();
  }

  Future<void> openLocationSettings() async {
    await HotspotManager.instance.openLocationSettings();
  }

  Future<void> openAppSettings() async {
    await HotspotManager.instance.openAppSettings();
  }

  /// Creates and starts hosting an offline multiplayer room.
  Future<bool> createRoom({
    required String roomName,
    required int maxPlayers,
    required int totalRounds,
    required int roundDurationSeconds,
  }) async {
    await leaveOrCloseRoom();

    await HotspotManager.instance.requestPermissions();
    final ip = await HotspotManager.instance.getLocalIpAddress() ?? '192.168.43.1';
    final hotspotStatus = await HotspotManager.instance.getHotspotStatus();

    final roomCode = (1000 + Random.secure().nextInt(9000)).toString();
    final customRoles = await LocalStorage.instance.loadCustomRoles();
    final allRoles = [
      ...GameRole.defaultMandatoryRoles(locked: true),
      ...customRoles,
    ];

    final hostPlayer = Player(
      id: _localPlayerId,
      name: _localPlayerName,
      isHost: true,
      isConnected: true,
    );

    _hostServer = HostServer(
      onJoinRequest: (playerId, playerName, code, reply) {
        final engine = _engine;
        if (engine == null) {
          reply(accepted: false, reason: 'Room closed');
          return;
        }
        final room = engine.room;
        if (code.isEmpty || code != room.roomCode) {
          reply(accepted: false, reason: 'Invalid or missing room code');
          return;
        }
        if (playerId == _localPlayerId) {
          reply(accepted: false, reason: 'Cannot impersonate host');
          return;
        }
        if (room.phase != GamePhase.lobby &&
            !room.players.any((p) => p.id == playerId)) {
          reply(accepted: false, reason: 'Game already in progress');
          return;
        }
        if (room.players.length >= room.maxPlayers &&
            !room.players.any((p) => p.id == playerId)) {
          reply(accepted: false, reason: 'Room is full');
          return;
        }
        reply(accepted: true);
        engine.addPlayer(Player(id: playerId, name: playerName));
      },
      onPlayerViewedRole: (playerId) {
        _engine?.markPlayerViewedRole(playerId);
      },
      onPoliceGuess: (playerId, suspectedPlayerId) {
        _engine?.submitPoliceGuess(
          actingPlayerId: playerId,
          suspectedPlayerId: suspectedPlayerId,
        );
      },
      onPlayerDisconnected: (playerId) {
        _engine?.removeOrDisconnectPlayer(playerId);
      },
    );

    final boundPort = await _hostServer!.start(port: AppConstants.tcpPort);

    final initialRoom = GameRoom(
      roomCode: roomCode,
      roomName: roomName.trim().isEmpty ? 'Kallanum Policum' : roomName.trim(),
      hostIp: ip,
      port: boundPort,
      maxPlayers: maxPlayers,
      totalRounds: totalRounds,
      roundDurationSeconds: roundDurationSeconds,
      players: [hostPlayer],
      roles: allRoles,
    );

    _engine = GameEngine(
      initialRoom: initialRoom,
      onStateChanged: (updatedRoom, assignments) {
        _hostServer?.broadcastRoomState(updatedRoom, assignments);
        _updateDiscoveryAdvertisement(updatedRoom);

        final prevPhase = state.room?.phase;
        final nextPhase = updatedRoom.phase;
        if (prevPhase != nextPhase) {
          if (nextPhase == GamePhase.roleReveal) {
            SoundManager.instance.playRoundStart();
          } else if (nextPhase == GamePhase.roundResult &&
              updatedRoom.lastRoundResult != null) {
            if (updatedRoom.lastRoundResult!.isPoliceCorrect) {
              SoundManager.instance.playPoliceCorrect();
            } else {
              SoundManager.instance.playKallanEscape();
            }
          }
        }

        state = state.copyWith(
          isHost: true,
          isInRoom: true,
          room: updatedRoom,
          myRole: assignments[_localPlayerId],
          clearMyRole: assignments[_localPlayerId] == null,
        );

        if (nextPhase == GamePhase.matchFinished && !state.matchSavedToHistory) {
          _saveMatchResult(updatedRoom);
        }
      },
    );

    state = GameSessionState(
      isHost: true,
      isInRoom: true,
      room: initialRoom,
      hotspotStatus: hotspotStatus,
    );

    await _updateDiscoveryAdvertisement(initialRoom);
    return true;
  }

  Future<void> _updateDiscoveryAdvertisement(GameRoom room) async {
    if (room.phase != GamePhase.lobby) {
      await _discovery.stopAdvertising();
      return;
    }
    await _discovery.updateAdvertisement(
      roomName: room.roomName,
      roomCode: room.roomCode,
      hostName: _localPlayerName,
      hostIp: room.hostIp,
      port: room.port,
      playerCount: room.players.length,
      maxPlayers: room.maxPlayers,
    );
  }

  /// Starts scanning for nearby hosted rooms over NSD + UDP broadcast.
  Future<void> startRoomDiscovery() async {
    await HotspotManager.instance.requestPermissions();
    await _discoverySub?.cancel();
    _discoverySub = _discovery.roomsStream.listen((rooms) {
      state = state.copyWith(discoveredRooms: rooms);
    });
    state = state.copyWith(isScanning: true, clearError: true);
    await _discovery.startDiscovery();
  }

  Future<void> stopRoomDiscovery() async {
    await _discoverySub?.cancel();
    _discoverySub = null;
    await _discovery.stopDiscovery();
    state = state.copyWith(isScanning: false);
  }

  /// Joins a room either from discovered list or manual Host IP + Room Code.
  Future<bool> joinRoom({
    required String hostIp,
    int port = AppConstants.tcpPort,
    String roomCode = '',
  }) async {
    await leaveOrCloseRoom(keepDiscovery: false);

    state = state.copyWith(isConnecting: true, clearError: true);

    _client = GameClient(
      onRoomState: (room, myRole) {
        final prevPhase = state.room?.phase;
        final nextPhase = room.phase;
        if (prevPhase != nextPhase) {
          if (nextPhase == GamePhase.roleReveal) {
            SoundManager.instance.playRoundStart();
          } else if (nextPhase == GamePhase.roundResult &&
              room.lastRoundResult != null) {
            if (room.lastRoundResult!.isPoliceCorrect) {
              SoundManager.instance.playPoliceCorrect();
            } else {
              SoundManager.instance.playKallanEscape();
            }
          }
        }

        state = state.copyWith(
          isHost: false,
          isInRoom: true,
          isConnecting: false,
          room: room,
          myRole: myRole,
          clearMyRole: myRole == null,
        );

        if (nextPhase == GamePhase.matchFinished && !state.matchSavedToHistory) {
          _saveMatchResult(room);
        }
      },
      onDisconnected: (reason) {
        state = state.copyWith(
          isInRoom: false,
          isConnecting: false,
          clearRoom: true,
          clearMyRole: true,
          connectionError: reason,
        );
      },
    );

    final ok = await _client!.connect(
      hostIp: hostIp.trim(),
      port: port,
      playerId: _localPlayerId,
      playerName: _localPlayerName,
      roomCode: roomCode.trim(),
    );

    if (!ok) {
      state = state.copyWith(
        isConnecting: false,
        connectionError: _client?.lastError ?? 'Could not connect to host',
      );
    } else {
      await stopRoomDiscovery();
    }
    return ok;
  }

  // Host configuration actions
  void updateRoomSettings({
    String? roomName,
    int? maxPlayers,
    int? totalRounds,
    int? roundDurationSeconds,
    bool? allowDuplicateCustomRoles,
    bool? lockDefaultPoints,
    List<GameRole>? roles,
  }) {
    if (!state.isHost) return;
    _engine?.updateRoomSettings(
      roomName: roomName,
      maxPlayers: maxPlayers,
      totalRounds: totalRounds,
      roundDurationSeconds: roundDurationSeconds,
      allowDuplicateCustomRoles: allowDuplicateCustomRoles,
      lockDefaultPoints: lockDefaultPoints,
      roles: roles,
    );
    if (roles != null) {
      LocalStorage.instance.saveCustomRoles(roles);
    }
  }

  Future<void> upsertCustomRole(GameRole role) async {
    final room = _engine?.room;
    if (room == null || !state.isHost) return;
    final list = List<GameRole>.from(room.roles);
    final idx = list.indexWhere((r) => r.id == role.id);
    if (idx >= 0) {
      list[idx] = role;
    } else {
      list.add(role);
    }
    updateRoomSettings(roles: list);
  }

  Future<void> deleteCustomRole(String roleId) async {
    final room = _engine?.room;
    if (room == null || !state.isHost) return;
    final updated =
        room.roles.where((r) => r.isMandatory || r.id != roleId).toList();
    updateRoomSettings(roles: updated);
  }

  void autoFillSampleCustomRoles() {
    final room = _engine?.room;
    if (room == null || !state.isHost) return;
    final current = List<GameRole>.from(room.roles);
    for (final preset in GameRole.presetCustomRoles()) {
      final idx = current.indexWhere((r) => r.id == preset.id);
      if (idx >= 0) {
        current[idx] = current[idx].copyWith(isEnabled: true);
      } else {
        current.add(preset);
      }
    }
    updateRoomSettings(roles: current);
  }

  String? startGameValidationError(AppLanguage lang) {
    final validation = _engine?.validateCurrentSetup();
    if (validation == null) return null;
    return validation.isValid ? null : validation.message(lang);
  }

  void startRound() {
    if (!state.isHost) return;
    state = state.copyWith(matchSavedToHistory: false);
    _engine?.startNextRound();
  }

  void markMyRoleViewed() {
    if (state.isHost) {
      _engine?.markPlayerViewedRole(_localPlayerId);
    } else {
      _client?.sendViewedRole(_localPlayerId);
    }
  }

  void forceProceedToGuessing() {
    if (!state.isHost) return;
    _engine?.beginPoliceGuessing();
  }

  void submitPoliceGuess(String suspectedPlayerId) {
    if (state.isHost) {
      _engine?.submitPoliceGuess(
        actingPlayerId: _localPlayerId,
        suspectedPlayerId: suspectedPlayerId,
      );
    } else {
      _client?.sendPoliceGuess(
        playerId: _localPlayerId,
        suspectedPlayerId: suspectedPlayerId,
      );
    }
  }

  void finishMatch() {
    if (!state.isHost) return;
    _engine?.finishMatch();
  }

  void resetToLobby() {
    if (!state.isHost) return;
    state = state.copyWith(matchSavedToHistory: false);
    _engine?.resetToLobby();
  }

  Future<void> _saveMatchResult(GameRoom room) async {
    state = state.copyWith(matchSavedToHistory: true);
    final standings = room.sortedLeaderboard;
    if (standings.isEmpty) return;
    await LocalStorage.instance.saveMatchHistory(
      MatchHistoryEntry(
        roomName: room.roomName,
        roundsPlayed: room.currentRound,
        winnerName: standings.first.name,
        winnerScore: standings.first.totalScore,
        playedAt: DateTime.now(),
        standings: standings,
      ),
    );
  }

  Future<void> leaveOrCloseRoom({bool keepDiscovery = false}) async {
    _engine?.dispose();
    _engine = null;
    await _discovery.stopAdvertising();
    if (!keepDiscovery) {
      await stopRoomDiscovery();
    }
    await _hostServer?.stop();
    _hostServer = null;
    await _client?.disconnect(notify: false);
    _client = null;
    await HotspotManager.instance.disconnectWifi();

    state = state.copyWith(
      isHost: false,
      isInRoom: false,
      clearRoom: true,
      clearMyRole: true,
      clearError: true,
      isConnecting: false,
      matchSavedToHistory: false,
    );
  }

  @override
  void dispose() {
    _engine?.dispose();
    _hostServer?.stop();
    _client?.disconnect(notify: false);
    _discovery.dispose();
    _discoverySub?.cancel();
    super.dispose();
  }
}

final gameSessionProvider =
    StateNotifierProvider<GameSessionNotifier, GameSessionState>(
  (ref) => GameSessionNotifier(ref),
);
