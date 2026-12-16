import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/app_strings.dart';
import '../models/player.dart';

/// Displays ranked cumulative player scores with delta from the latest round.
class LeaderboardCard extends StatelessWidget {
  final List<Player> players;
  final String localPlayerId;
  final AppStrings strings;
  final bool showRoundDelta;

  const LeaderboardCard({
    super.key,
    required this.players,
    required this.localPlayerId,
    required this.strings,
    this.showRoundDelta = true,
  });

  @override
  Widget build(BuildContext context) {
    final sorted = List<Player>.from(players)
      ..sort((a, b) => b.totalScore.compareTo(a.totalScore));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.leaderboard_rounded, color: AppTheme.royalGold),
                const SizedBox(width: 8),
                Text(
                  strings.leaderboardTitle,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...List.generate(sorted.length, (index) {
              final player = sorted[index];
              final isMe = player.id == localPlayerId;
              final rankColor = switch (index) {
                0 => AppTheme.royalGold,
                1 => const Color(0xFFCBD5E1),
                2 => const Color(0xFFD97706),
                _ => AppTheme.textSecondary,
              };

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: isMe
                      ? AppTheme.royalGold.withValues(alpha: 0.12)
                      : AppTheme.surfaceDark,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isMe ? AppTheme.royalGold : AppTheme.cardBorder,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      margin: const EdgeInsets.only(right: 10),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: rankColor.withValues(alpha: 0.16),
                        border: Border.all(
                          color: rankColor.withValues(alpha: index < 3 ? 0.85 : 0.35),
                        ),
                      ),
                      child: Text(
                        '${index + 1}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: rankColor,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              player.name,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          if (player.isHost) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.royalGold.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'HOST',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.royalGold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (showRoundDelta && player.lastRoundScore > 0)
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: Text(
                          '+${player.lastRoundScore}',
                          style: const TextStyle(
                            color: AppTheme.emerald,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    Text(
                      '${player.totalScore}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: AppTheme.royalGold,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
