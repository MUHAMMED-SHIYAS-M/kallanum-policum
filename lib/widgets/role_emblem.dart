import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../models/game_role.dart';

/// Resolves accent color for a mandatory or custom character role.
Color roleAccentColor(GameRole role) {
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

/// Luxury metallic vector emblem replacing raw emojis across all screens.
class RoleEmblem extends StatelessWidget {
  final GameRole? role;
  final String? iconKey;
  final Color? accentColor;
  final double size;
  final bool showBorder;

  const RoleEmblem({
    super.key,
    this.role,
    this.iconKey,
    this.accentColor,
    this.size = 44,
    this.showBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor =
        accentColor ?? (role != null ? roleAccentColor(role!) : AppTheme.emerald);
    final key = iconKey ?? role?.emoji ?? 'shield';
    final mandatory = role?.mandatoryType ?? _inferMandatoryFromKey(key);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.25, -0.35),
          radius: 0.95,
          colors: [
            effectiveColor.withValues(alpha: 0.28),
            const Color(0xFF151F30),
            const Color(0xFF0B101A),
          ],
        ),
        border: showBorder
            ? Border.all(
                color: effectiveColor.withValues(alpha: 0.72),
                width: size >= 72 ? 2.0 : 1.3,
              )
            : null,
        boxShadow: [
          BoxShadow(
            color: effectiveColor.withValues(alpha: 0.22),
            blurRadius: size * 0.35,
            spreadRadius: 0,
          ),
        ],
      ),
      child: Center(
        child: _buildGlyph(mandatory, key, effectiveColor, size * 0.52),
      ),
    );
  }

  static MandatoryRoleType? _inferMandatoryFromKey(String key) {
    return switch (key) {
      '👑' || 'crown' || 'raja' => MandatoryRoleType.raja,
      '🏛️' || '🏛' || 'pillar' || 'manthri' => MandatoryRoleType.manthri,
      '👮' || 'badge' || 'police' => MandatoryRoleType.police,
      '🕵️' || '🕵' || 'mask' || 'kallan' => MandatoryRoleType.kallan,
      _ => null,
    };
  }

  Widget _buildGlyph(
    MandatoryRoleType? mandatory,
    String key,
    Color color,
    double glyphSize,
  ) {
    if (mandatory != null) {
      return CustomPaint(
        size: Size(glyphSize, glyphSize),
        painter: _MandatoryCrestPainter(type: mandatory, color: color),
      );
    }

    final iconData = switch (key) {
      '🛡️' || '🛡' || 'shield' => Icons.shield_outlined,
      '⚔️' || '⚔' || 'sword' => Icons.gavel_rounded,
      '👁️' || '👁' || 'eye' => Icons.visibility_rounded,
      '🎖️' || '🎖' || 'medal' => Icons.military_tech_rounded,
      '💎' || 'gem' => Icons.diamond_outlined,
      '📜' || 'scroll' => Icons.history_edu_rounded,
      '🏹' || 'bow' => Icons.gps_fixed_rounded,
      '🦅' || 'eagle' => Icons.workspace_premium_rounded,
      '🗡️' || '🗡' || 'dagger' => Icons.bolt_rounded,
      _ => Icons.auto_awesome_rounded,
    };
    return Icon(iconData, size: glyphSize, color: color);
  }
}

/// Custom vector crest painter for the 4 signature roles (Raja, Manthri, Police, Kallan).
class _MandatoryCrestPainter extends CustomPainter {
  final MandatoryRoleType type;
  final Color color;

  const _MandatoryCrestPainter({required this.type, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.085).clamp(1.4, 3.8)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = color.withValues(alpha: 0.24)
      ..style = PaintingStyle.fill;

    final solid = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    switch (type) {
      case MandatoryRoleType.raja:
        // Sharp royal 3-peak crown with jewel dots
        final path = Path()
          ..moveTo(w * 0.12, h * 0.78)
          ..lineTo(w * 0.08, h * 0.34)
          ..lineTo(w * 0.31, h * 0.54)
          ..lineTo(w * 0.50, h * 0.20)
          ..lineTo(w * 0.69, h * 0.54)
          ..lineTo(w * 0.92, h * 0.34)
          ..lineTo(w * 0.88, h * 0.78)
          ..close();
        canvas.drawPath(path, fill);
        canvas.drawPath(path, stroke);
        canvas.drawLine(
          Offset(w * 0.16, h * 0.88),
          Offset(w * 0.84, h * 0.88),
          stroke,
        );
        canvas.drawCircle(Offset(w * 0.50, h * 0.16), w * 0.055, solid);
        canvas.drawCircle(Offset(w * 0.08, h * 0.29), w * 0.045, solid);
        canvas.drawCircle(Offset(w * 0.92, h * 0.29), w * 0.045, solid);
        break;

      case MandatoryRoleType.manthri:
        // Classical royal court temple/pillar crest
        final pediment = Path()
          ..moveTo(w * 0.10, h * 0.34)
          ..lineTo(w * 0.50, h * 0.12)
          ..lineTo(w * 0.90, h * 0.34)
          ..close();
        canvas.drawPath(pediment, fill);
        canvas.drawPath(pediment, stroke);
        for (final x in [0.24, 0.50, 0.76]) {
          canvas.drawLine(
            Offset(w * x, h * 0.38),
            Offset(w * x, h * 0.76),
            stroke,
          );
        }
        canvas.drawLine(
          Offset(w * 0.12, h * 0.80),
          Offset(w * 0.88, h * 0.80),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.08, h * 0.90),
          Offset(w * 0.92, h * 0.90),
          stroke,
        );
        break;

      case MandatoryRoleType.police:
        // Precision police shield with inner emblem star
        final shield = Path()
          ..moveTo(w * 0.50, h * 0.10)
          ..lineTo(w * 0.86, h * 0.24)
          ..lineTo(w * 0.82, h * 0.56)
          ..quadraticBezierTo(w * 0.76, h * 0.80, w * 0.50, h * 0.92)
          ..quadraticBezierTo(w * 0.24, h * 0.80, w * 0.18, h * 0.56)
          ..lineTo(w * 0.14, h * 0.24)
          ..close();
        canvas.drawPath(shield, fill);
        canvas.drawPath(shield, stroke);
        // Center diamond star
        final star = Path()
          ..moveTo(w * 0.50, h * 0.32)
          ..lineTo(w * 0.62, h * 0.49)
          ..lineTo(w * 0.50, h * 0.66)
          ..lineTo(w * 0.38, h * 0.49)
          ..close();
        canvas.drawPath(star, solid);
        break;

      case MandatoryRoleType.kallan:
        // Sleek noir domino mask emblem
        final mask = Path()
          ..moveTo(w * 0.08, h * 0.44)
          ..quadraticBezierTo(w * 0.28, h * 0.26, w * 0.50, h * 0.42)
          ..quadraticBezierTo(w * 0.72, h * 0.26, w * 0.92, h * 0.44)
          ..quadraticBezierTo(w * 0.90, h * 0.72, w * 0.66, h * 0.68)
          ..quadraticBezierTo(w * 0.56, h * 0.66, w * 0.50, h * 0.56)
          ..quadraticBezierTo(w * 0.44, h * 0.66, w * 0.34, h * 0.68)
          ..quadraticBezierTo(w * 0.10, h * 0.72, w * 0.08, h * 0.44)
          ..close();
        canvas.drawPath(mask, fill);
        canvas.drawPath(mask, stroke);
        // Sharp eye slits
        final eyeBg = Paint()
          ..color = const Color(0xFF0B101A)
          ..style = PaintingStyle.fill;
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(w * 0.31, h * 0.51),
            width: w * 0.20,
            height: h * 0.13,
          ),
          eyeBg,
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(w * 0.69, h * 0.51),
            width: w * 0.20,
            height: h * 0.13,
          ),
          eyeBg,
        );
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _MandatoryCrestPainter oldDelegate) =>
      oldDelegate.type != type || oldDelegate.color != color;
}
