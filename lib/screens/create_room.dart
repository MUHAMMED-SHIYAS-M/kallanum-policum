import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/app_strings.dart';
import '../core/utils/sound_manager.dart';
import '../game/game_session_provider.dart';
import '../widgets/clay_widgets.dart';
import '../widgets/wifi_qr_card.dart';

/// Host setup screen with 3D Claymorphism cards, Local-Only Hotspot toggle,
/// scannable Wi-Fi QR code, and match configuration.
class CreateRoomScreen extends ConsumerStatefulWidget {
  const CreateRoomScreen({super.key});

  @override
  ConsumerState<CreateRoomScreen> createState() => _CreateRoomScreenState();
}

class _CreateRoomScreenState extends ConsumerState<CreateRoomScreen> {
  final TextEditingController _roomNameCtrl = TextEditingController();
  int _maxPlayers = 8;
  int _totalRounds = 5;
  int _roundDurationSeconds = 0;
  bool _startingHotspot = false;
  bool _creatingRoom = false;
  bool _initializedName = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(gameSessionProvider.notifier).refreshHotspotStatus();
    });
  }

  @override
  void dispose() {
    _roomNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _toggleHotspot() async {
    SoundManager.instance.playTap();
    setState(() => _startingHotspot = true);
    final notifier = ref.read(gameSessionProvider.notifier);
    final current = ref.read(gameSessionProvider).hotspotStatus;

    if (current.isActive) {
      await notifier.stopLocalOnlyHotspot();
    } else {
      final result = await notifier.startLocalOnlyHotspot();
      if (!result.isActive && mounted && result.message != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result.message!)),
        );
      }
    }
    if (mounted) {
      setState(() => _startingHotspot = false);
    }
  }

  Future<void> _launchLobby() async {
    SoundManager.instance.playTap();
    setState(() => _creatingRoom = true);
    final ok = await ref.read(gameSessionProvider.notifier).createRoom(
          roomName: _roomNameCtrl.text.trim(),
          maxPlayers: _maxPlayers,
          totalRounds: _totalRounds,
          roundDurationSeconds: _roundDurationSeconds,
        );
    if (!mounted) return;
    setState(() => _creatingRoom = false);
    if (ok) {
      context.go('/lobby');
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(appPreferencesProvider);
    final session = ref.watch(gameSessionProvider);
    final s = AppStrings(prefs.language);

    if (!_initializedName) {
      _roomNameCtrl.text = s.defaultRoomName;
      _initializedName = true;
    }

    final hotspot = session.hotspotStatus;

    return Scaffold(
      appBar: AppBar(title: Text(s.createRoomTitle)),
      body: ClayBackdrop(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClayContainer(
                  tintColor:
                      hotspot.isActive ? AppTheme.emerald : AppTheme.royalGold,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.wifi_tethering_rounded,
                            color: hotspot.isActive
                                ? AppTheme.emerald
                                : AppTheme.royalGold,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              s.hotspotSetupTitle,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          if (hotspot.isActive)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.emerald.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: AppTheme.emerald.withValues(alpha: 0.6),
                                ),
                              ),
                              child: Text(
                                s.hotspotActive,
                                style: const TextStyle(
                                  color: AppTheme.emerald,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        s.hotspotInstructions,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      if (hotspot.isActive) ...[
                        const SizedBox(height: 14),
                        if (hotspot.ssid != null &&
                            hotspot.ssid!.isNotEmpty) ...[
                          WifiQrCard(
                            ssid: hotspot.ssid!,
                            passphrase: hotspot.passphrase ?? '',
                            strings: s,
                          ),
                          const SizedBox(height: 12),
                        ],
                        ClayWell(
                          accentColor: AppTheme.emerald,
                          child: Column(
                            children: [
                              _InfoRow(
                                label: s.ssidLabel,
                                value: hotspot.ssid ?? '-',
                              ),
                              const SizedBox(height: 6),
                              _InfoRow(
                                label: s.passwordLabel,
                                value: hotspot.passphrase ?? '-',
                              ),
                              if (hotspot.ipAddress != null) ...[
                                const SizedBox(height: 6),
                                _InfoRow(
                                  label: s.hostIpLabel,
                                  value: hotspot.ipAddress!,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                      if (!hotspot.isActive &&
                          hotspot.message != null &&
                          hotspot.message!.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        ClayWell(
                          accentColor: AppTheme.kallanCrimson,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                hotspot.message!,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFFFCA5A5),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (hotspot.errorCode == 'PERMISSION_REQUIRED' ||
                                  hotspot.errorCode == 'SECURITY_EXCEPTION') ...[
                                const SizedBox(height: 10),
                                OutlinedButton.icon(
                                  onPressed: () {
                                    ref
                                        .read(gameSessionProvider.notifier)
                                        .openAppSettings();
                                  },
                                  icon: const Icon(
                                    Icons.admin_panel_settings_rounded,
                                  ),
                                  label: Text(s.openAppSettingsBtn),
                                ),
                              ] else if (hotspot.errorCode ==
                                  'LOCATION_DISABLED') ...[
                                const SizedBox(height: 10),
                                OutlinedButton.icon(
                                  onPressed: () {
                                    ref
                                        .read(gameSessionProvider.notifier)
                                        .openLocationSettings();
                                  },
                                  icon: const Icon(Icons.location_on_rounded),
                                  label: Text(s.enableLocationBtn),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      ClayButton(
                        color: hotspot.isActive
                            ? AppTheme.kallanCrimson
                            : AppTheme.royalGold,
                        deepColor: hotspot.isActive
                            ? AppTheme.kallanCrimsonDeep
                            : AppTheme.royalGoldDeep,
                        foregroundColor: hotspot.isActive
                            ? Colors.white
                            : const Color(0xFF1D1300),
                        onPressed: _startingHotspot ? null : _toggleHotspot,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_startingHotspot)
                              const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            else
                              Icon(
                                hotspot.isActive
                                    ? Icons.portable_wifi_off_rounded
                                    : Icons.wifi_tethering_rounded,
                              ),
                            const SizedBox(width: 10),
                            Text(
                              hotspot.isActive
                                  ? s.stopLocalHotspot
                                  : s.startLocalHotspot,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () {
                          ref
                              .read(gameSessionProvider.notifier)
                              .openPhoneHotspotSettings();
                        },
                        icon: const Icon(Icons.settings_ethernet_rounded),
                        label: Text(s.openPhoneHotspot),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                ClayContainer(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _roomNameCtrl,
                        decoration: InputDecoration(
                          labelText: s.roomNameLabel,
                          prefixIcon: const Icon(
                            Icons.meeting_room_rounded,
                            color: AppTheme.royalGold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            s.maxPlayersLabel,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            '$_maxPlayers',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.royalGold,
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: _maxPlayers.toDouble(),
                        min: AppConstants.minPlayers.toDouble(),
                        max: AppConstants.maxConfigurablePlayers.toDouble(),
                        divisions: AppConstants.maxConfigurablePlayers -
                            AppConstants.minPlayers,
                        activeColor: AppTheme.royalGold,
                        onChanged: (val) =>
                            setState(() => _maxPlayers = val.round()),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        s.roundsLabel,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: AppConstants.roundCountOptions.map((r) {
                          final selected = _totalRounds == r;
                          return ChoiceChip(
                            label: Text(r == 0 ? s.unlimited : '$r'),
                            selected: selected,
                            selectedColor:
                                AppTheme.royalGold.withValues(alpha: 0.25),
                            onSelected: (_) => setState(() => _totalRounds = r),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        s.roundTimerLabel,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: AppConstants.roundDurationOptions.map((sec) {
                          final selected = _roundDurationSeconds == sec;
                          return ChoiceChip(
                            label: Text(
                              sec == 0 ? s.noTimer : '$sec ${s.secondsShort}',
                            ),
                            selected: selected,
                            selectedColor:
                                AppTheme.royalGold.withValues(alpha: 0.25),
                            onSelected: (_) =>
                                setState(() => _roundDurationSeconds = sec),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                ClayButton(
                  color: AppTheme.royalGold,
                  deepColor: AppTheme.royalGoldDeep,
                  onPressed: _creatingRoom ? null : _launchLobby,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_creatingRoom)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else
                        const Icon(Icons.play_arrow_rounded),
                      const SizedBox(width: 8),
                      Text(s.launchLobby),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppTheme.textSecondary)),
        SelectableText(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }
}
