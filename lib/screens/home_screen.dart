import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/app_strings.dart';
import '../core/utils/app_updater.dart';
import '../core/utils/sound_manager.dart';
import '../game/game_session_provider.dart';
import '../models/game_role.dart';
import '../widgets/how_to_play_sheet.dart';
import '../widgets/role_emblem.dart';

/// Home screen with player profile, language switcher, and Host / Join entry points.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _nameController = TextEditingController();
  bool _syncedInitialName = false;
  AppUpdateInfo? _availableUpdate;
  double? _downloadProgress;

  @override
  void initState() {
    super.initState();
    _checkForUpdatesQuietly();
  }

  Future<void> _checkForUpdatesQuietly() async {
    final update = await AppUpdater.instance.checkForUpdate();
    if (mounted && update != null) {
      setState(() => _availableUpdate = update);
    }
  }

  Future<void> _startUpdate(AppStrings s) async {
    final update = _availableUpdate;
    if (update == null || _downloadProgress != null) return;
    setState(() => _downloadProgress = 0.0);
    final outcome = await AppUpdater.instance.downloadAndInstall(
      update,
      onProgress: (p) {
        if (mounted) setState(() => _downloadProgress = p);
      },
    );
    if (!mounted) return;
    setState(() => _downloadProgress = null);
    if (outcome == 'PERMISSION_NEEDED') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.installPermissionPrompt)),
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  bool _ensureNameValid(AppStrings s) {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.nameRequired)),
      );
      return false;
    }
    ref.read(appPreferencesProvider.notifier).setPlayerName(name);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(appPreferencesProvider);
    final s = AppStrings(prefs.language);

    if (prefs.initialized && !_syncedInitialName) {
      _nameController.text = prefs.playerName;
      _syncedInitialName = true;
    }

    return Scaffold(
      body: SafeArea(
        child: Container(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.8),
              radius: 1.1,
              colors: [
                Color(0xFF1A2842),
                AppTheme.bgDark,
              ],
            ),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () {
                        SoundManager.instance.playTap();
                        ref.read(appPreferencesProvider.notifier).toggleLanguage();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.cardDark,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppTheme.cardBorder),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.translate_rounded,
                              size: 18,
                              color: AppTheme.royalGold,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              prefs.language == AppLanguage.ml
                                  ? 'മലയാളം / EN'
                                  : 'EN / മലയാളം',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        IconButton(
                          tooltip: prefs.soundEnabled ? s.soundOn : s.soundOff,
                          onPressed: () {
                            ref
                                .read(appPreferencesProvider.notifier)
                                .toggleSound();
                          },
                          icon: Icon(
                            prefs.soundEnabled
                                ? Icons.volume_up_rounded
                                : Icons.volume_off_rounded,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        IconButton(
                          tooltip: s.gameHistory,
                          onPressed: () {
                            SoundManager.instance.playTap();
                            context.push('/history');
                          },
                          icon: const Icon(
                            Icons.history_rounded,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        IconButton(
                          tooltip: s.howToPlay,
                          onPressed: () {
                            SoundManager.instance.playTap();
                            HowToPlaySheet.show(context, s);
                          },
                          icon: const Icon(
                            Icons.help_outline_rounded,
                            color: AppTheme.royalGold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Center(
                  child: Container(
                    width: 108,
                    height: 108,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(
                        color: AppTheme.royalGold.withValues(alpha: 0.75),
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.royalGold.withValues(alpha: 0.25),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Image.asset(
                        'assets/images/app_icon.png',
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  s.appTitle,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                        color: AppTheme.royalGold,
                        letterSpacing: 0.3,
                      ),
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Text(
                    'KALLAN & POLICE',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      letterSpacing: 3.0,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.cardDark.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(
                        color: AppTheme.royalGold.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (int i = 0; i < 4; i++) ...[
                          if (i > 0) const SizedBox(width: 10),
                          RoleEmblem(
                            role: GameRole.defaultMandatoryRoles()[i],
                            size: 34,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (_availableUpdate != null) ...[
                  const SizedBox(height: 16),
                  Card(
                    color: AppTheme.emerald.withValues(alpha: 0.14),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.system_update_rounded,
                                color: AppTheme.emerald,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  s.updateAvailableTitle,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.emerald,
                                  ),
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () =>
                                    setState(() => _availableUpdate = null),
                              ),
                            ],
                          ),
                          Text(
                            _downloadProgress != null
                                ? '${s.downloadingUpdate} ${(_downloadProgress! * 100).round()}%'
                                : s.updateAvailableBody(
                                    _availableUpdate!.versionLabel,
                                  ),
                            style: const TextStyle(fontSize: 13),
                          ),
                          const SizedBox(height: 10),
                          if (_downloadProgress != null)
                            LinearProgressIndicator(
                              value: _downloadProgress,
                              color: AppTheme.emerald,
                            )
                          else
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppTheme.emerald,
                                foregroundColor: Colors.black,
                              ),
                              onPressed: () => _startUpdate(s),
                              icon: const Icon(Icons.download_rounded),
                              label: Text(s.updateNowBtn),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Text(
                  s.appSubtitle,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 26),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.yourName,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(
                            hintText: s.enterNameHint,
                            prefixIcon: const Icon(
                              Icons.person_rounded,
                              color: AppTheme.royalGold,
                            ),
                          ),
                          onChanged: (value) {
                            ref
                                .read(appPreferencesProvider.notifier)
                                .setPlayerName(value);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                _ActionHeroCard(
                  icon: Icons.wifi_tethering_rounded,
                  accentColor: AppTheme.royalGold,
                  title: s.hostGame,
                  subtitle: s.hostGameDesc,
                  onTap: () {
                    SoundManager.instance.playTap();
                    if (_ensureNameValid(s)) {
                      context.push('/create-room');
                    }
                  },
                ),
                const SizedBox(height: 14),
                _ActionHeroCard(
                  icon: Icons.wifi_find_rounded,
                  accentColor: AppTheme.policeBlue,
                  title: s.joinGame,
                  subtitle: s.joinGameDesc,
                  onTap: () {
                    SoundManager.instance.playTap();
                    if (_ensureNameValid(s)) {
                      context.push('/join-room');
                    }
                  },
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceDark,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.cardBorder),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.signal_wifi_off_rounded,
                        color: AppTheme.emerald,
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          s.isMl
                              ? '100% ഓഫ്‌ലൈൻ · മൊബൈൽ ഡാറ്റയും ഇന്റർനെറ്റും ആവശ്യമില്ല'
                              : '100% Offline · Works in the same room with zero internet',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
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

class _ActionHeroCard extends StatelessWidget {
  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionHeroCard({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              accentColor.withValues(alpha: 0.18),
              AppTheme.cardDark,
            ],
          ),
          border: Border.all(color: accentColor.withValues(alpha: 0.55), width: 1.4),
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: accentColor, size: 30),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              color: accentColor,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}
