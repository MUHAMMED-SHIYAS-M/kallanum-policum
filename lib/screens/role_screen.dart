import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/app_strings.dart';
import '../core/utils/sound_manager.dart';
import '../game/game_session_provider.dart';
import '../models/game_room.dart';
import '../widgets/clay_widgets.dart';
import '../widgets/role_card_widget.dart';

/// Private 3D Claymorphism character reveal screen on each player's phone.
class RoleScreen extends ConsumerStatefulWidget {
  const RoleScreen({super.key});

  @override
  ConsumerState<RoleScreen> createState() => _RoleScreenState();
}

class _RoleScreenState extends ConsumerState<RoleScreen> {
  bool _isRevealed = false;
  bool _hasPeekedOnce = false;

  @override
  Widget build(BuildContext context) {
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
      } else if (next.room!.phase == GamePhase.policeGuessing ||
          next.room!.phase == GamePhase.roundResult ||
          next.room!.phase == GamePhase.matchFinished) {
        context.go('/game');
      }
    });

    final room = session.room;
    final role = session.myRole;
    if (room == null || role == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(
          room.isUnlimitedRounds
              ? '${s.roundLabel} ${room.currentRound}'
              : '${s.roundLabel} ${room.currentRound} / ${room.totalRounds}',
        ),
      ),
      body: ClayBackdrop(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
            child: Column(
              children: [
                ClayContainer(
                  tintColor: AppTheme.kallanCrimson,
                  borderRadius: 18,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  depth: 0.7,
                  child: Row(
                    children: [
                      const Icon(
                        Icons.privacy_tip_rounded,
                        color: AppTheme.kallanCrimson,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          s.keepSecretWarning,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                RoleCardWidget(
                  role: role,
                  strings: s,
                  isRevealed: _isRevealed,
                  onToggleReveal: () {
                    SoundManager.instance.playCardFlip();
                    setState(() {
                      _isRevealed = !_isRevealed;
                      if (_isRevealed) _hasPeekedOnce = true;
                    });
                  },
                ),
                const Spacer(),
                ClayButton(
                  color: AppTheme.royalGold,
                  deepColor: AppTheme.royalGoldDeep,
                  onPressed: _hasPeekedOnce
                      ? () {
                          SoundManager.instance.playTap();
                          setState(() => _isRevealed = false);
                          ref
                              .read(gameSessionProvider.notifier)
                              .markMyRoleViewed();
                          context.go('/game');
                        }
                      : null,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.visibility_off_rounded),
                      const SizedBox(width: 8),
                      Text(s.hideAndContinue),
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
