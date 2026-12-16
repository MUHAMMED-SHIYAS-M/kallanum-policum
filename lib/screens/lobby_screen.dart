import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/app_strings.dart';
import '../core/utils/sound_manager.dart';
import '../game/game_session_provider.dart';
import '../models/game_role.dart';
import '../models/game_room.dart';
import '../widgets/custom_role_dialog.dart';
import '../widgets/role_emblem.dart';

/// Multiplayer lobby where players gather and the Host configures characters & rules.
class LobbyScreen extends ConsumerWidget {
  const LobbyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(appPreferencesProvider);
    final session = ref.watch(gameSessionProvider);
    final s = AppStrings(prefs.language);

    ref.listen<GameSessionState>(gameSessionProvider, (prev, next) {
      if (!next.isInRoom || next.room == null) {
        if (context.mounted) {
          context.go('/');
        }
        return;
      }
      if (next.room!.phase == GamePhase.roleReveal &&
          prev?.room?.phase != GamePhase.roleReveal) {
        context.go('/role');
      } else if (next.room!.phase != GamePhase.lobby &&
          next.room!.phase != GamePhase.roleReveal) {
        context.go('/game');
      }
    });

    final room = session.room;
    if (room == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final validationError = session.isHost
        ? ref
            .read(gameSessionProvider.notifier)
            .startGameValidationError(prefs.language)
        : null;

    return DefaultTabController(
      length: session.isHost ? 3 : 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(room.roomName),
          leading: IconButton(
            icon: const Icon(Icons.close_rounded),
            tooltip: session.isHost ? s.closeRoom : s.leaveRoom,
            onPressed: () async {
              await ref.read(gameSessionProvider.notifier).leaveOrCloseRoom();
              if (context.mounted) context.go('/');
            },
          ),
          bottom: TabBar(
            indicatorColor: AppTheme.royalGold,
            labelColor: AppTheme.royalGold,
            unselectedLabelColor: AppTheme.textSecondary,
            tabs: [
              Tab(
                icon: const Icon(Icons.group_rounded),
                text: '${s.playersTab} (${room.players.length})',
              ),
              Tab(
                icon: const Icon(Icons.theater_comedy_rounded),
                text: s.charactersTab,
              ),
              if (session.isHost)
                Tab(
                  icon: const Icon(Icons.tune_rounded),
                  text: s.settingsTab,
                ),
            ],
          ),
        ),
        body: Column(
          children: [
            // Room Info Banner
            Container(
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.cardDark,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: AppTheme.royalGold.withValues(alpha: 0.4),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _MetaBadge(
                        label: s.roomCodeLabel,
                        value: '#${room.roomCode}',
                        highlight: true,
                      ),
                      _MetaBadge(
                        label: s.hostIpLabel,
                        value: room.hostIp,
                      ),
                      _MetaBadge(
                        label: s.roundsLabel,
                        value: room.isUnlimitedRounds
                            ? s.unlimited
                            : '${room.totalRounds}',
                      ),
                    ],
                  ),
                  if (session.isHost && session.hotspotStatus.isActive) ...[
                    const Divider(height: 18, color: AppTheme.cardBorder),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Wi-Fi: ${session.hotspotStatus.ssid ?? ""}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.emerald,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Pass: ${session.hotspotStatus.passphrase ?? ""}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.emerald,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            // Tab Views
            Expanded(
              child: TabBarView(
                children: [
                  _PlayersTab(
                    room: room,
                    localPlayerId: prefs.localPlayerId,
                    strings: s,
                  ),
                  _CharactersTab(
                    room: room,
                    isHost: session.isHost,
                    strings: s,
                    lang: prefs.language,
                  ),
                  if (session.isHost)
                    _SettingsTab(
                      room: room,
                      strings: s,
                    ),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            decoration: const BoxDecoration(
              color: AppTheme.surfaceDark,
              border: Border(top: BorderSide(color: AppTheme.cardBorder)),
            ),
            child: session.isHost
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (validationError != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: AppTheme.kallanCrimson.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppTheme.kallanCrimson.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Text(
                            validationError,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFFFCA5A5),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                      ElevatedButton.icon(
                        onPressed: validationError == null
                            ? () {
                                SoundManager.instance.playTap();
                                ref
                                    .read(gameSessionProvider.notifier)
                                    .startRound();
                              }
                            : null,
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text(s.startGame),
                      ),
                    ],
                  )
                : Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: 12),
                        Flexible(
                          child: Text(
                            s.waitingForHostStart,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _MetaBadge extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _MetaBadge({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 2),
        SelectableText(
          value,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: highlight ? AppTheme.royalGold : AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _PlayersTab extends StatelessWidget {
  final GameRoom room;
  final String localPlayerId;
  final AppStrings strings;

  const _PlayersTab({
    required this.room,
    required this.localPlayerId,
    required this.strings,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      children: [
        if (room.players.length < AppConstants.minPlayers)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              strings.waitingForPlayers,
              style: const TextStyle(
                color: AppTheme.royalGold,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ...room.players.map((player) {
          final isMe = player.id == localPlayerId;
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppTheme.cardDark,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isMe ? AppTheme.royalGold : AppTheme.cardBorder,
              ),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: player.isHost
                      ? AppTheme.royalGold.withValues(alpha: 0.2)
                      : AppTheme.policeBlue.withValues(alpha: 0.2),
                  child: Icon(
                    player.isHost ? Icons.star_rounded : Icons.person_rounded,
                    color:
                        player.isHost ? AppTheme.royalGold : AppTheme.policeBlue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    player.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (player.isHost)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.royalGold.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'HOST',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.royalGold,
                      ),
                    ),
                  ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

class _CharactersTab extends ConsumerWidget {
  final GameRoom room;
  final bool isHost;
  final AppStrings strings;
  final AppLanguage lang;

  const _CharactersTab({
    required this.room,
    required this.isHost,
    required this.strings,
    required this.lang,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mandatory = room.roles.where((r) => r.isMandatory).toList();
    final custom = room.roles.where((r) => !r.isMandatory).toList();
    final neededCustom =
        (room.players.length - AppConstants.minPlayers).clamp(0, 100);
    final enabledCustomCount = custom.where((r) => r.isEnabled).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        if (isHost) ...[
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: Text(strings.lockDefaultPointsLabel),
                  value: room.lockDefaultPoints,
                  activeThumbColor: AppTheme.royalGold,
                  onChanged: (val) {
                    ref
                        .read(gameSessionProvider.notifier)
                        .updateRoomSettings(lockDefaultPoints: val);
                  },
                ),
                const Divider(height: 1, color: AppTheme.cardBorder),
                SwitchListTile(
                  title: Text(strings.allowDuplicatesLabel),
                  value: room.allowDuplicateCustomRoles,
                  activeThumbColor: AppTheme.royalGold,
                  onChanged: (val) {
                    ref
                        .read(gameSessionProvider.notifier)
                        .updateRoomSettings(allowDuplicateCustomRoles: val);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        Text(
          strings.mandatoryRolesTitle,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        ...mandatory.map((role) {
          return _RoleTile(
            role: role,
            lang: lang,
            canEdit: isHost && !room.lockDefaultPoints,
            canToggle: false,
            canDelete: false,
            onEdit: () async {
              final updated = await CustomRoleDialog.show(
                context,
                strings: strings,
                existingRole: role,
              );
              if (updated != null) {
                ref.read(gameSessionProvider.notifier).upsertCustomRole(updated);
              }
            },
          );
        }),

        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${strings.customRolesTitle} ($enabledCustomCount / $neededCustom)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (isHost)
              TextButton.icon(
                onPressed: () async {
                  final created = await CustomRoleDialog.show(
                    context,
                    strings: strings,
                  );
                  if (created != null) {
                    ref
                        .read(gameSessionProvider.notifier)
                        .upsertCustomRole(created);
                  }
                },
                icon: const Icon(Icons.add_rounded),
                label: Text(strings.addCustomRole),
              ),
          ],
        ),
        if (isHost && enabledCustomCount < neededCustom)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: OutlinedButton.icon(
              onPressed: () {
                ref
                    .read(gameSessionProvider.notifier)
                    .autoFillSampleCustomRoles();
              },
              icon: const Icon(Icons.auto_fix_high_rounded),
              label: Text(strings.autoFillRoles),
            ),
          ),
        ...custom.map((role) {
          return _RoleTile(
            role: role,
            lang: lang,
            canEdit: isHost,
            canToggle: isHost,
            canDelete: isHost,
            onToggle: (val) {
              ref
                  .read(gameSessionProvider.notifier)
                  .upsertCustomRole(role.copyWith(isEnabled: val));
            },
            onEdit: () async {
              final updated = await CustomRoleDialog.show(
                context,
                strings: strings,
                existingRole: role,
              );
              if (updated != null) {
                ref.read(gameSessionProvider.notifier).upsertCustomRole(updated);
              }
            },
            onDelete: () {
              ref.read(gameSessionProvider.notifier).deleteCustomRole(role.id);
            },
          );
        }),
      ],
    );
  }
}

class _RoleTile extends StatelessWidget {
  final GameRole role;
  final AppLanguage lang;
  final bool canEdit;
  final bool canToggle;
  final bool canDelete;
  final ValueChanged<bool>? onToggle;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _RoleTile({
    required this.role,
    required this.lang,
    required this.canEdit,
    required this.canToggle,
    required this.canDelete,
    this.onToggle,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: role.isEnabled ? AppTheme.cardBorder : const Color(0xFF1F2937),
        ),
      ),
      child: Row(
        children: [
          RoleEmblem(role: role, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  role.dualDisplayName(),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: role.isEnabled
                        ? AppTheme.textPrimary
                        : AppTheme.textSecondary,
                  ),
                ),
                Text(
                  '${role.points} pts',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.royalGold,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (canEdit)
            IconButton(
              icon: const Icon(Icons.edit_rounded, size: 20),
              onPressed: onEdit,
            ),
          if (canDelete)
            IconButton(
              icon: const Icon(
                Icons.delete_outline_rounded,
                size: 20,
                color: AppTheme.kallanCrimson,
              ),
              onPressed: onDelete,
            ),
          if (canToggle)
            Switch(
              value: role.isEnabled,
              activeThumbColor: AppTheme.royalGold,
              onChanged: onToggle,
            ),
          if (role.isMandatory && !canEdit)
            const Padding(
              padding: EdgeInsets.only(right: 8),
              child: Icon(
                Icons.lock_outline_rounded,
                size: 18,
                color: AppTheme.textSecondary,
              ),
            ),
        ],
      ),
    );
  }
}

class _SettingsTab extends ConsumerWidget {
  final GameRoom room;
  final AppStrings strings;

  const _SettingsTab({
    required this.room,
    required this.strings,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      strings.maxPlayersLabel,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      '${room.maxPlayers}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        color: AppTheme.royalGold,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: room.maxPlayers.toDouble(),
                  min: AppConstants.minPlayers.toDouble(),
                  max: AppConstants.maxConfigurablePlayers.toDouble(),
                  divisions: AppConstants.maxConfigurablePlayers -
                      AppConstants.minPlayers,
                  activeColor: AppTheme.royalGold,
                  onChanged: (val) {
                    ref
                        .read(gameSessionProvider.notifier)
                        .updateRoomSettings(maxPlayers: val.round());
                  },
                ),
                const SizedBox(height: 12),
                Text(
                  strings.roundsLabel,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: AppConstants.roundCountOptions.map((r) {
                    return ChoiceChip(
                      label: Text(r == 0 ? strings.unlimited : '$r'),
                      selected: room.totalRounds == r,
                      selectedColor: AppTheme.royalGold.withValues(alpha: 0.25),
                      onSelected: (_) {
                        ref
                            .read(gameSessionProvider.notifier)
                            .updateRoomSettings(totalRounds: r);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Text(
                  strings.roundTimerLabel,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: AppConstants.roundDurationOptions.map((sec) {
                    return ChoiceChip(
                      label: Text(
                        sec == 0
                            ? strings.noTimer
                            : '$sec ${strings.secondsShort}',
                      ),
                      selected: room.roundDurationSeconds == sec,
                      selectedColor: AppTheme.royalGold.withValues(alpha: 0.25),
                      onSelected: (_) {
                        ref
                            .read(gameSessionProvider.notifier)
                            .updateRoomSettings(roundDurationSeconds: sec);
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
