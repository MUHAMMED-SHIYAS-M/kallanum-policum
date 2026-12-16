import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/app_strings.dart';
import '../models/game_role.dart';
import 'role_emblem.dart';

/// Interactive 3D flip card that privately reveals a player's secret role.
class RoleCardWidget extends StatefulWidget {
  final GameRole role;
  final AppStrings strings;
  final bool isRevealed;
  final VoidCallback onToggleReveal;

  const RoleCardWidget({
    super.key,
    required this.role,
    required this.strings,
    required this.isRevealed,
    required this.onToggleReveal,
  });

  @override
  State<RoleCardWidget> createState() => _RoleCardWidgetState();
}

class _RoleCardWidgetState extends State<RoleCardWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
      value: widget.isRevealed ? 1.0 : 0.0,
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutBack,
    );
  }

  @override
  void didUpdateWidget(covariant RoleCardWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRevealed != oldWidget.isRevealed) {
      if (widget.isRevealed) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _accentForRole(GameRole role) {
    switch (role.mandatoryType) {
      case MandatoryRoleType.raja:
        return AppTheme.royalGold;
      case MandatoryRoleType.manthri:
        return AppTheme.manthriPurple;
      case MandatoryRoleType.police:
        return AppTheme.policeBlue;
      case MandatoryRoleType.kallan:
        return AppTheme.kallanCrimson;
      case null:
        return AppTheme.emerald;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onToggleReveal,
      child: AnimatedBuilder(
        animation: _animation,
        builder: (context, child) {
          final angle = _animation.value * math.pi;
          final showFront = angle < (math.pi / 2);

          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..rotateY(angle),
            child: showFront
                ? _buildHiddenBack()
                : Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()..rotateY(math.pi),
                    child: _buildRevealedFront(),
                  ),
          );
        },
      ),
    );
  }

  Widget _buildHiddenBack() {
    return Container(
      width: double.infinity,
      height: 360,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1D2940), Color(0xFF101726)],
        ),
        border: Border.all(
          color: AppTheme.royalGold.withValues(alpha: 0.45),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.royalGold.withValues(alpha: 0.14),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.royalGold.withValues(alpha: 0.14),
              border: Border.all(
                color: AppTheme.royalGold.withValues(alpha: 0.5),
                width: 1.5,
              ),
            ),
            child: const Icon(
              Icons.visibility_off_rounded,
              size: 40,
              color: AppTheme.royalGold,
            ),
          ),
          const SizedBox(height: 22),
          Text(
            widget.strings.yourSecretRole,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.royalGold.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              widget.strings.tapToReveal,
              style: const TextStyle(
                color: AppTheme.royalGold,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRevealedFront() {
    final accent = _accentForRole(widget.role);
    String? tip;
    if (widget.role.mandatoryType == MandatoryRoleType.police) {
      tip = widget.strings.policeSecretTip;
    } else if (widget.role.mandatoryType == MandatoryRoleType.kallan) {
      tip = widget.strings.kallanSecretTip;
    }

    return Container(
      width: double.infinity,
      height: 360,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: 0.24),
            AppTheme.cardDark,
            const Color(0xFF0E1523),
          ],
        ),
        border: Border.all(color: accent, width: 2.2),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.28),
            blurRadius: 32,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          RoleEmblem(
            role: widget.role,
            accentColor: accent,
            size: 102,
          ),
          const SizedBox(height: 16),
          Text(
            widget.role.nameMl.isNotEmpty
                ? widget.role.nameMl
                : widget.role.nameEn,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
              height: 1.3,
            ),
          ),
          if (widget.role.nameEn.isNotEmpty &&
              widget.role.nameEn != widget.role.nameMl)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                widget.role.nameEn,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: accent,
                ),
              ),
            ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: accent.withValues(alpha: 0.5)),
            ),
            child: Text(
              '${widget.role.points} ${widget.strings.pointsLabel}',
              style: TextStyle(
                color: accent,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
          ),
          if (tip != null) ...[
            const SizedBox(height: 14),
            Text(
              tip,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
