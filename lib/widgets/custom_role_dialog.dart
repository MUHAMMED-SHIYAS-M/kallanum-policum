import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/app_strings.dart';
import '../models/game_role.dart';
import 'role_emblem.dart';

/// Dialog allowing the Host to create or edit a character's names, emoji, and points.
class CustomRoleDialog extends StatefulWidget {
  final AppStrings strings;
  final GameRole? existingRole;

  const CustomRoleDialog({
    super.key,
    required this.strings,
    this.existingRole,
  });

  static Future<GameRole?> show(
    BuildContext context, {
    required AppStrings strings,
    GameRole? existingRole,
  }) {
    return showDialog<GameRole>(
      context: context,
      builder: (_) => CustomRoleDialog(
        strings: strings,
        existingRole: existingRole,
      ),
    );
  }

  @override
  State<CustomRoleDialog> createState() => _CustomRoleDialogState();
}

class _CustomRoleDialogState extends State<CustomRoleDialog> {
  static const _iconKeys = [
    'shield',
    'sword',
    'eye',
    'medal',
    'gem',
    'scroll',
    'bow',
    'eagle',
    'dagger',
    'spark',
  ];

  late final TextEditingController _nameEnCtrl;
  late final TextEditingController _nameMlCtrl;
  late final TextEditingController _pointsCtrl;
  late String _selectedEmoji;

  @override
  void initState() {
    super.initState();
    final role = widget.existingRole;
    _nameEnCtrl = TextEditingController(text: role?.nameEn ?? '');
    _nameMlCtrl = TextEditingController(text: role?.nameMl ?? '');
    _pointsCtrl =
        TextEditingController(text: (role?.points ?? 250).toString());
    _selectedEmoji = role?.emoji ?? 'shield';
  }

  @override
  void dispose() {
    _nameEnCtrl.dispose();
    _nameMlCtrl.dispose();
    _pointsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final isMandatory = widget.existingRole?.isMandatory ?? false;

    return AlertDialog(
      backgroundColor: AppTheme.cardDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Text(
        widget.existingRole == null ? s.addCustomRole : s.editBtn,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isMandatory) ...[
              Text(s.emojiLabel, style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _iconKeys.map((key) {
                  final selected = key == _selectedEmoji;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedEmoji = key),
                    child: Container(
                      width: 46,
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? AppTheme.royalGold.withValues(alpha: 0.16)
                            : AppTheme.surfaceDark,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected
                              ? AppTheme.royalGold
                              : AppTheme.cardBorder,
                        ),
                      ),
                      child: RoleEmblem(
                        iconKey: key,
                        accentColor:
                            selected ? AppTheme.royalGold : AppTheme.emerald,
                        size: 34,
                        showBorder: false,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
            ],
            TextField(
              controller: _nameEnCtrl,
              enabled: !isMandatory,
              decoration: InputDecoration(labelText: s.roleNameEn),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameMlCtrl,
              enabled: !isMandatory,
              decoration: InputDecoration(labelText: s.roleNameMl),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _pointsCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: s.pointsLabel),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.cancelBtn),
        ),
        FilledButton(
          onPressed: () {
            final en = _nameEnCtrl.text.trim();
            final ml = _nameMlCtrl.text.trim();
            if (en.isEmpty && ml.isEmpty) return;
            final pts = int.tryParse(_pointsCtrl.text.trim()) ?? 0;
            final existing = widget.existingRole;
            final role = GameRole(
              id: existing?.id ??
                  'custom_${DateTime.now().millisecondsSinceEpoch}',
              nameEn: en.isNotEmpty ? en : ml,
              nameMl: ml.isNotEmpty ? ml : en,
              emoji: _selectedEmoji,
              points: pts.clamp(0, 100000),
              isMandatory: existing?.isMandatory ?? false,
              isLocked: existing?.isLocked ?? false,
              isEnabled: existing?.isEnabled ?? true,
              mandatoryType: existing?.mandatoryType,
            );
            Navigator.of(context).pop(role);
          },
          child: Text(s.saveBtn),
        ),
      ],
    );
  }
}
