import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/app_strings.dart';
import '../models/game_role.dart';
import 'role_emblem.dart';

/// Modal bottom sheet explaining offline Wi-Fi hotspot play and scoring rules.
class HowToPlaySheet extends StatelessWidget {
  final AppStrings strings;

  const HowToPlaySheet({super.key, required this.strings});

  static void show(BuildContext context, AppStrings strings) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.cardDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => HowToPlaySheet(strings: strings),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.cardBorder,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(Icons.menu_book_rounded, color: AppTheme.royalGold),
                  const SizedBox(width: 10),
                  Text(
                    strings.howToPlay,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                strings.rulesOverview,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _RolePill(
                    role: GameRole.defaultMandatoryRoles()[0],
                    label: 'രാജാവ് / Raja',
                    pts: '1000',
                  ),
                  _RolePill(
                    role: GameRole.defaultMandatoryRoles()[1],
                    label: 'മന്ത്രി / Manthri',
                    pts: '800',
                  ),
                  _RolePill(
                    role: GameRole.defaultMandatoryRoles()[2],
                    label: 'പോലീസ് / Police',
                    pts: '500',
                  ),
                  _RolePill(
                    role: GameRole.defaultMandatoryRoles()[3],
                    label: 'കള്ളൻ / Kallan',
                    pts: '0',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RolePill extends StatelessWidget {
  final GameRole role;
  final String label;
  final String pts;

  const _RolePill({
    required this.role,
    required this.label,
    required this.pts,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          RoleEmblem(role: role, size: 28),
          const SizedBox(width: 8),
          Text(
            '$label · $pts',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
