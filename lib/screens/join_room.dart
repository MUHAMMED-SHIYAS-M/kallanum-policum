import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/app_strings.dart';
import '../core/utils/sound_manager.dart';
import '../game/game_session_provider.dart';
import '../networking/network_discovery.dart';

/// Client screen for discovering local Wi-Fi rooms via NSD/UDP or joining by IP/Code.
class JoinRoomScreen extends ConsumerStatefulWidget {
  const JoinRoomScreen({super.key});

  @override
  ConsumerState<JoinRoomScreen> createState() => _JoinRoomScreenState();
}

class _JoinRoomScreenState extends ConsumerState<JoinRoomScreen> {
  final TextEditingController _ipCtrl =
      TextEditingController(text: '192.168.43.1');
  final TextEditingController _codeCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(gameSessionProvider.notifier).startRoomDiscovery();
    });
  }

  @override
  void dispose() {
    _ipCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _connectToRoom({
    required String hostIp,
    int port = AppConstants.tcpPort,
    String roomCode = '',
  }) async {
    SoundManager.instance.playTap();
    final ok = await ref.read(gameSessionProvider.notifier).joinRoom(
          hostIp: hostIp,
          port: port,
          roomCode: roomCode,
        );
    if (!mounted) return;
    if (ok) {
      context.go('/lobby');
    } else {
      final err = ref.read(gameSessionProvider).connectionError;
      if (err != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err)),
        );
      }
    }
  }

  Future<void> _connectManual() async {
    final code = _codeCtrl.text.trim();
    final rooms = ref.read(gameSessionProvider).discoveredRooms;

    if (code.isNotEmpty) {
      DiscoveredRoom? matched;
      for (final room in rooms) {
        if (room.roomCode == code) {
          matched = room;
          break;
        }
      }
      if (matched != null) {
        await _connectToRoom(
          hostIp: matched.hostIp,
          port: matched.port,
          roomCode: matched.roomCode,
        );
        return;
      }
    }

    final ip = _ipCtrl.text.trim();
    if (ip.isEmpty) return;
    await _connectToRoom(hostIp: ip, roomCode: code);
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(appPreferencesProvider);
    final session = ref.watch(gameSessionProvider);
    final s = AppStrings(prefs.language);

    return Scaffold(
      appBar: AppBar(
        title: Text(s.joinRoomTitle),
        actions: [
          IconButton(
            tooltip: s.rescan,
            onPressed: () {
              ref.read(gameSessionProvider.notifier).startRoomDiscovery();
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.policeBlue.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppTheme.policeBlue.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.wifi_rounded, color: AppTheme.policeBlue),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        s.joinWifiHint,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textPrimary,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Discovered Rooms
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    s.nearbyRooms,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  if (session.isScanning)
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (session.discoveredRooms.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.radar_rounded,
                          size: 40,
                          color: AppTheme.textSecondary,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          s.noRoomsFound,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 12),
                        TextButton.icon(
                          onPressed: () {
                            ref
                                .read(gameSessionProvider.notifier)
                                .startRoomDiscovery();
                          },
                          icon: const Icon(Icons.refresh_rounded),
                          label: Text(s.rescan),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...session.discoveredRooms.map((room) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        leading: CircleAvatar(
                          backgroundColor:
                              AppTheme.royalGold.withValues(alpha: 0.18),
                          child: const Icon(
                            Icons.meeting_room_rounded,
                            color: AppTheme.royalGold,
                          ),
                        ),
                        title: Text(
                          room.roomName,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${room.hostName} · #${room.roomCode} · ${room.playerCount}/${room.maxPlayers}',
                        ),
                        trailing: FilledButton(
                          onPressed: session.isConnecting
                              ? null
                              : () => _connectToRoom(
                                    hostIp: room.hostIp,
                                    port: room.port,
                                    roomCode: room.roomCode,
                                  ),
                          child: Text(s.connectBtn),
                        ),
                      ),
                    ),
                  );
                }),

              const SizedBox(height: 22),

              // Manual Join
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.manualJoinTitle,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _codeCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: s.roomCodeLabel,
                          hintText: '4-digit code',
                          prefixIcon: const Icon(Icons.pin_rounded),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _ipCtrl,
                        keyboardType: TextInputType.url,
                        decoration: InputDecoration(
                          labelText: s.hostIpLabel,
                          hintText: s.hostIpHint,
                          prefixIcon: const Icon(Icons.router_rounded),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: ['192.168.43.1', '192.168.49.1'].map((preset) {
                          return ActionChip(
                            label: Text(preset),
                            onPressed: () => _ipCtrl.text = preset,
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton(
                        onPressed: session.isConnecting ? null : _connectManual,
                        child: Text(
                          session.isConnecting ? s.connecting : s.connectBtn,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
