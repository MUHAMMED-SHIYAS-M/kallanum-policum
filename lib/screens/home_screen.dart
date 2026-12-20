import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/app_strings.dart';
import '../core/utils/app_updater.dart';
import '../core/utils/sound_manager.dart';
import '../game/game_session_provider.dart';
import '../models/game_role.dart';
import '../widgets/clay_widgets.dart';
import '../widgets/how_to_play_sheet.dart';
import '../widgets/role_emblem.dart';

/// Home screen with 3D Claymorphism cards, player profile, language toggle, and Host/Join actions.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver {
  final TextEditingController _nameController = TextEditingController();
  bool _syncedInitialName = false;
  AppUpdateInfo? _availableUpdate;
  double? _downloadProgress;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkForUpdatesQuietly();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _availableUpdate == null) {
      _checkForUpdatesQuietly();
    }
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
    WidgetsBinding.instance.removeObserver(this);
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
      body: ClayBackdrop(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () {
                        SoundManager.instance.playTap();
                        ref.read(appPreferencesProvider.notifier).toggleLanguage();
                      },
                      child: ClayContainer(
                        borderRadius: 24,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                        depth: 0.65,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.translate_rounded,
                              size: 17,
                              color: AppTheme.royalGold,
                            ),
                            const SizedBox(width: 7),
                            Text(
                              prefs.language == AppLanguage.ml
                                  ? 'മലയാളം / EN'
                                  : 'EN / മലയാളം',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        _ClayIconPill(
                          tooltip: prefs.soundEnabled ? s.soundOn : s.soundOff,
                          icon: prefs.soundEnabled
                              ? Icons.volume_up_rounded
                              : Icons.volume_off_rounded,
                          color: AppTheme.textSecondary,
                          onTap: () {
                            ref
                                .read(appPreferencesProvider.notifier)
                                .toggleSound();
                          },
                        ),
                        const SizedBox(width: 8),
                        _ClayIconPill(
                          tooltip: s.gameHistory,
                          icon: Icons.history_rounded,
                          color: AppTheme.textSecondary,
                          onTap: () {
                            SoundManager.instance.playTap();
                            context.push('/history');
                          },
                        ),
                        const SizedBox(width: 8),
                        _ClayIconPill(
                          tooltip: s.howToPlay,
                          icon: Icons.help_outline_rounded,
                          color: AppTheme.royalGold,
                          onTap: () {
                            SoundManager.instance.playTap();
                            HowToPlaySheet.show(context, s);
                          },
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Center(
                  child: ClayContainer(
                    width: 120,
                    height: 120,
                    borderRadius: 34,
                    tintColor: AppTheme.royalGold,
                    padding: const EdgeInsets.all(6),
                    depth: 1.15,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: Image.asset(
                        'assets/images/app_icon.png',
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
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
                      letterSpacing: 3.2,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Center(
                  child: ClayContainer(
                    borderRadius: 32,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    depth: 0.7,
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
                  ClayContainer(
                    tintColor: AppTheme.emerald,
                    padding: const EdgeInsets.all(16),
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
                          ClayButton(
                            color: AppTheme.emerald,
                            deepColor: AppTheme.emeraldDeep,
                            foregroundColor: const Color(0xFF041D12),
                            height: 46,
                            onPressed: () => _startUpdate(s),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.download_rounded),
                                const SizedBox(width: 8),
                                Text(s.updateNowBtn),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Text(
                  s.appSubtitle,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 22),
                ClayContainer(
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
                const SizedBox(height: 18),
                _ClayHeroActionCard(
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
                _ClayHeroActionCard(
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
                const SizedBox(height: 20),
                ClayWell(
                  accentColor: AppTheme.emerald,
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
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Center(
                  child: Opacity(
                    opacity: 0.5,
                    child: Column(
                      children: [
                        Container(
                          width: 44,
                          height: 1.5,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(2),
                            gradient: const LinearGradient(
                              colors: [
                                Colors.transparent,
                                AppTheme.royalGold,
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'CREATED BY SHIYAS',
                          style: TextStyle(
                            fontSize: 11,
                            letterSpacing: 3.4,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textSecondary,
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
      ),
    );
  }
}

class _ClayIconPill extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ClayIconPill({
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: ClayContainer(
          width: 42,
          height: 42,
          borderRadius: 15,
          padding: EdgeInsets.zero,
          depth: 0.55,
          child: Center(
            child: Icon(icon, size: 20, color: color),
          ),
        ),
      ),
    );
  }
}

class _ClayHeroActionCard extends StatefulWidget {
  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ClayHeroActionCard({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  State<_ClayHeroActionCard> createState() => _ClayHeroActionCardState();
}

class _ClayHeroActionCardState extends State<_ClayHeroActionCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 110),
        child: ClayContainer(
          tintColor: widget.accentColor,
          depth: _pressed ? 0.6 : 1.1,
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      widget.accentColor.withValues(alpha: 0.34),
                      widget.accentColor.withValues(alpha: 0.14),
                    ],
                  ),
                  border: Border.all(
                    color: widget.accentColor.withValues(alpha: 0.6),
                  ),
                ),
                child: Icon(widget.icon, color: widget.accentColor, size: 30),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.subtitle,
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
                color: widget.accentColor,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
