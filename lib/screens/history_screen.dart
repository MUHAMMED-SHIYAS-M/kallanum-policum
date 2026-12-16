import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/app_strings.dart';
import '../core/utils/local_storage.dart';
import '../game/game_session_provider.dart';
import '../widgets/clay_widgets.dart';

/// Displays locally stored offline match history in 3D Claymorphism cards.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  late Future<List<MatchHistoryEntry>> _future;

  @override
  void initState() {
    super.initState();
    _future = LocalStorage.instance.loadMatchHistory();
  }

  Future<void> _clear() async {
    await LocalStorage.instance.clearMatchHistory();
    setState(() {
      _future = LocalStorage.instance.loadMatchHistory();
    });
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(appPreferencesProvider);
    final s = AppStrings(prefs.language);

    return Scaffold(
      appBar: AppBar(
        title: Text(s.gameHistory),
        actions: [
          IconButton(
            tooltip: s.clearHistory,
            onPressed: _clear,
            icon: const Icon(Icons.delete_sweep_rounded),
          ),
        ],
      ),
      body: ClayBackdrop(
        child: FutureBuilder<List<MatchHistoryEntry>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final entries = snapshot.data ?? const [];
            if (entries.isEmpty) {
              return Center(
                child: Text(
                  s.noHistory,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: entries.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = entries[index];
                final dateStr =
                    '${item.playedAt.day}/${item.playedAt.month}/${item.playedAt.year}';
                return ClayContainer(
                  padding: EdgeInsets.zero,
                  depth: 0.85,
                  child: ExpansionTile(
                    leading: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppTheme.royalGold.withValues(alpha: 0.16),
                        border: Border.all(
                          color: AppTheme.royalGold.withValues(alpha: 0.65),
                        ),
                      ),
                      child: const Icon(
                        Icons.emoji_events_rounded,
                        color: AppTheme.royalGold,
                        size: 22,
                      ),
                    ),
                    title: Text(
                      '${item.roomName} · ${item.winnerName}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '$dateStr · ${item.roundsPlayed} ${s.roundsLabel} · ${item.winnerScore} pts',
                    ),
                    children: item.standings.map((player) {
                      return ListTile(
                        dense: true,
                        title: Text(player.name),
                        trailing: Text(
                          '${player.totalScore}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.royalGold,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
