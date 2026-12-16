import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/app_strings.dart';
import '../core/utils/sound_manager.dart';
import '../game/game_session_provider.dart';
import '../models/game_role.dart';
import '../models/game_room.dart';
import '../models/player.dart';
import '../widgets/clay_widgets.dart';
import '../widgets/leaderboard_card.dart';
import '../widgets/role_emblem.dart';

/// Common multiplayer game screen in 3D Claymorphism handling Police guessing,
/// round reveal, scoring, and match podium.
class GameScreen extends ConsumerWidget {
  const GameScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(appPreferencesProvider);
    final session = ref.watch(gameSessionProvider);
    final s = AppStrings(prefs.language);

    ref.listen<GameSessionState>(gameSessionProvider, (prev, next) {
      if (!next.isInRoom || next.room == null) {
        context.go('/');
        return;
      }
      if (next.room!.phase == GamePhase.lobby) {
        context.go('/lobby');
      } else if (next.room!.phase == GamePhase.roleReveal &&
          prev?.room?.phase != GamePhase.roleReveal) {
        context.go('/role');
      }
    });

    final room = session.room;
    if (room == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final roundText = room.isUnlimitedRounds
        ? '${s.roundLabel} ${room.currentRound}'
        : '${s.roundLabel} ${room.currentRound} / ${room.totalRounds}';

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text('${s.commonGameTitle} · $roundText'),
        actions: [
          IconButton(
            tooltip: session.isHost ? s.closeRoom : s.leaveRoom,
            icon: const Icon(Icons.exit_to_app_rounded),
            onPressed: () async {
              await ref.read(gameSessionProvider.notifier).leaveOrCloseRoom();
              if (context.mounted) context.go('/');
            },
          ),
        ],
      ),
      body: ClayBackdrop(
        child: SafeArea(
          child: switch (room.phase) {
            GamePhase.roleReveal => _WaitingViewsSection(
                room: room,
                isHost: session.isHost,
                strings: s,
              ),
            GamePhase.policeGuessing => _PoliceGuessingSection(
                room: room,
                myRole: session.myRole,
                localPlayerId: prefs.localPlayerId,
                strings: s,
              ),
            GamePhase.roundResult => _RoundResultSection(
                room: room,
                isHost: session.isHost,
                localPlayerId: prefs.localPlayerId,
                strings: s,
                lang: prefs.language,
              ),
            GamePhase.matchFinished => _MatchFinishedSection(
                room: room,
                isHost: session.isHost,
                localPlayerId: prefs.localPlayerId,
                strings: s,
              ),
            GamePhase.lobby => const SizedBox.shrink(),
          },
        ),
      ),
    );
  }
}

class _WaitingViewsSection extends ConsumerWidget {
  final GameRoom room;
  final bool isHost;
  final AppStrings strings;

  const _WaitingViewsSection({
    required this.room,
    required this.isHost,
    required this.strings,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewedCount = room.players.where((p) => p.hasViewedRole).length;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          ClayContainer(
            tintColor: AppTheme.royalGold,
            child: Column(
              children: [
                const CircularProgressIndicator(color: AppTheme.royalGold),
                const SizedBox(height: 16),
                Text(
                  '${strings.readyPlayersLabel}: $viewedCount / ${room.players.length}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: room.players.map((p) {
                    return Chip(
                      avatar: Icon(
                        p.hasViewedRole
                            ? Icons.check_circle_rounded
                            : Icons.hourglass_top_rounded,
                        size: 18,
                        color: p.hasViewedRole
                            ? AppTheme.emerald
                            : AppTheme.textSecondary,
                      ),
                      label: Text(p.name),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const Spacer(),
          if (isHost)
            ClayButton(
              color: AppTheme.policeBlue,
              deepColor: AppTheme.policeBlueDeep,
              foregroundColor: Colors.white,
              onPressed: () {
                SoundManager.instance.playTap();
                ref.read(gameSessionProvider.notifier).forceProceedToGuessing();
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.local_police_rounded),
                  const SizedBox(width: 8),
                  Text(strings.proceedToGuessBtn),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _PoliceGuessingSection extends ConsumerWidget {
  final GameRoom room;
  final GameRole? myRole;
  final String localPlayerId;
  final AppStrings strings;

  const _PoliceGuessingSection({
    required this.room,
    required this.myRole,
    required this.localPlayerId,
    required this.strings,
  });

  Future<void> _confirmGuess(
    BuildContext context,
    WidgetRef ref,
    Player suspect,
  ) async {
    SoundManager.instance.playTap();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(strings.confirmSuspectTitle),
        content: Text(strings.confirmSuspectBody(suspect.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(strings.cancelBtn),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.policeBlue,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(strings.accuseBtn),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      ref.read(gameSessionProvider.notifier).submitPoliceGuess(suspect.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPolice = myRole?.mandatoryType == MandatoryRoleType.police;
    final suspects =
        room.players.where((p) => p.id != localPlayerId).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
      children: [
        if (room.roundDurationSeconds > 0) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: ClayContainer(
              tintColor: room.remainingSeconds <= 10
                  ? AppTheme.kallanCrimson
                  : AppTheme.royalGold,
              borderRadius: 18,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              depth: 0.7,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.timer_rounded, color: AppTheme.royalGold),
                  const SizedBox(width: 8),
                  Text(
                    '${strings.timeRemaining}: ${room.remainingSeconds} ${strings.secondsShort}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (isPolice) ...[
          ClayContainer(
            tintColor: AppTheme.policeBlue,
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                const RoleEmblem(
                  iconKey: 'police',
                  accentColor: AppTheme.policeBlue,
                  size: 56,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    strings.policeSelectKallan,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: 1.28,
            ),
            itemCount: suspects.length,
            itemBuilder: (context, index) {
              final suspect = suspects[index];
              return GestureDetector(
                onTap: () => _confirmGuess(context, ref, suspect),
                child: ClayContainer(
                  tintColor: AppTheme.policeBlue,
                  borderRadius: 22,
                  padding: const EdgeInsets.all(14),
                  depth: 0.9,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CircleAvatar(
                        radius: 22,
                        backgroundColor: Color(0x334F8BFF),
                        child: Icon(
                          Icons.person_search_rounded,
                          color: AppTheme.policeBlue,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        suspect.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ] else ...[
          ClayContainer(
            tintColor: AppTheme.policeBlue,
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const RoleEmblem(
                  iconKey: 'kallan',
                  accentColor: AppTheme.policeBlue,
                  size: 84,
                ),
                const SizedBox(height: 16),
                Text(
                  strings.waitingPoliceGuess,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                if (myRole != null)
                  Chip(
                    avatar: RoleEmblem(role: myRole!, size: 22),
                    label: Text(
                      '${myRole!.dualDisplayName()} · ${myRole!.points} pts',
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          LeaderboardCard(
            players: room.players,
            localPlayerId: localPlayerId,
            strings: strings,
            showRoundDelta: false,
          ),
        ],
      ],
    );
  }
}

class _RoundResultSection extends ConsumerWidget {
  final GameRoom room;
  final bool isHost;
  final String localPlayerId;
  final AppStrings strings;
  final AppLanguage lang;

  const _RoundResultSection({
    required this.room,
    required this.isHost,
    required this.localPlayerId,
    required this.strings,
    required this.lang,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = room.lastRoundResult;
    if (result == null) return const SizedBox.shrink();

    final bannerColor =
        result.isPoliceCorrect ? AppTheme.emerald : AppTheme.kallanCrimson;
    final bannerTitle = result.timedOut
        ? strings.timeoutRound
        : (result.isPoliceCorrect
            ? strings.policeWonRound
            : strings.kallanWonRound);

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
      children: [
        ClayContainer(
          tintColor: bannerColor,
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
              RoleEmblem(
                iconKey: result.isPoliceCorrect ? 'police' : 'kallan',
                accentColor: bannerColor,
                size: 76,
              ),
              const SizedBox(height: 12),
              Text(
                bannerTitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: bannerColor,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ClayContainer(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                strings.revealedRoles,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              ...room.players.map((player) {
                final role = result.revealedRoles[player.id];
                final pts = result.roundScores[player.id] ?? 0;
                final wasSuspected = result.suspectedPlayerId == player.id;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ClayWell(
                    accentColor: wasSuspected ? AppTheme.royalGold : null,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        RoleEmblem(
                          role: role,
                          iconKey: role?.emoji ?? 'shield',
                          size: 40,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                player.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                              if (role != null)
                                Text(
                                  role.dualDisplayName(),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Text(
                          '+$pts',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: pts > 0
                                ? AppTheme.emerald
                                : AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 16),
        LeaderboardCard(
          players: room.players,
          localPlayerId: localPlayerId,
          strings: strings,
        ),
        const SizedBox(height: 20),
        if (isHost) ...[
          if (room.hasMoreRounds)
            ClayButton(
              color: AppTheme.royalGold,
              deepColor: AppTheme.royalGoldDeep,
              onPressed: () {
                SoundManager.instance.playTap();
                ref.read(gameSessionProvider.notifier).startRound();
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.skip_next_rounded),
                  const SizedBox(width: 8),
                  Text(strings.nextRoundBtn),
                ],
              ),
            ),
          if (room.hasMoreRounds) const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () {
              SoundManager.instance.playTap();
              ref.read(gameSessionProvider.notifier).finishMatch();
            },
            icon: const Icon(Icons.flag_rounded),
            label: Text(strings.finishMatchBtn),
          ),
        ],
      ],
    );
  }
}

class _MatchFinishedSection extends ConsumerWidget {
  final GameRoom room;
  final bool isHost;
  final String localPlayerId;
  final AppStrings strings;

  const _MatchFinishedSection({
    required this.room,
    required this.isHost,
    required this.localPlayerId,
    required this.strings,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final standings = room.sortedLeaderboard;
    final champion = standings.isNotEmpty ? standings.first : null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
      children: [
        ClayContainer(
          tintColor: AppTheme.royalGold,
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppTheme.royalGold.withValues(alpha: 0.35),
                      const Color(0xFF151F30),
                    ],
                  ),
                  border: Border.all(color: AppTheme.royalGold, width: 2),
                ),
                child: const Icon(
                  Icons.emoji_events_rounded,
                  size: 46,
                  color: AppTheme.royalGold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                strings.matchOverTitle,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              if (champion != null) ...[
                const SizedBox(height: 8),
                Text(
                  '${strings.winnerLabel}: ${champion.name}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.royalGold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${champion.totalScore} ${strings.pointsLabel}',
                  style: const TextStyle(
                    fontSize: 15,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        LeaderboardCard(
          players: room.players,
          localPlayerId: localPlayerId,
          strings: strings,
          showRoundDelta: false,
        ),
        const SizedBox(height: 20),
        if (isHost) ...[
          ClayButton(
            color: AppTheme.royalGold,
            deepColor: AppTheme.royalGoldDeep,
            onPressed: () {
              SoundManager.instance.playTap();
              ref.read(gameSessionProvider.notifier).resetToLobby();
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.replay_rounded),
                const SizedBox(width: 8),
                Text(strings.playAgainBtn),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        OutlinedButton.icon(
          onPressed: () async {
            await ref.read(gameSessionProvider.notifier).leaveOrCloseRoom();
            if (context.mounted) context.go('/');
          },
          icon: const Icon(Icons.home_rounded),
          label: Text(strings.backHomeBtn),
        ),
      ],
    );
  }
}
