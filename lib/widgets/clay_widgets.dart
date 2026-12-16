import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';

/// Ambient midnight-velvet gradient backdrop designed so 3D clay cards pop cleanly.
class ClayBackdrop extends StatelessWidget {
  final Widget child;

  const ClayBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.bgDark,
            AppTheme.bgMid,
            Color(0xFF0E1122),
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -110,
            left: -70,
            child: IgnorePointer(
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppTheme.royalGold.withValues(alpha: 0.12),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -120,
            right: -60,
            child: IgnorePointer(
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppTheme.policeBlue.withValues(alpha: 0.12),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Tactile 3D Claymorphism container with puffed bevel gradient, inner rim, and
/// soft ambient dual shadows.
class ClayContainer extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final Color? tintColor;
  final double depth;
  final double? width;
  final double? height;

  const ClayContainer({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.margin,
    this.borderRadius = 26,
    this.tintColor,
    this.depth = 1.0,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final tint = tintColor;
    final topColor = tint != null
        ? Color.lerp(AppTheme.clayHighlight, tint, 0.22)!
        : AppTheme.clayHighlight;
    final midColor = tint != null
        ? Color.lerp(AppTheme.cardDark, tint, 0.14)!
        : AppTheme.cardDark;
    final botColor = tint != null
        ? Color.lerp(AppTheme.surfaceDark, tint, 0.10)!
        : AppTheme.surfaceDark;

    return Container(
      width: width,
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [topColor, midColor, botColor],
        ),
        border: Border.all(
          color: tint != null
              ? tint.withValues(alpha: 0.42)
              : Colors.white.withValues(alpha: 0.11),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: (tint ?? Colors.white).withValues(alpha: tint != null ? 0.16 : 0.05),
            offset: Offset(-4 * depth, -4 * depth),
            blurRadius: 12 * depth,
          ),
          BoxShadow(
            color: AppTheme.clayShadowDark.withValues(alpha: 0.78),
            offset: Offset(7 * depth, 12 * depth),
            blurRadius: 24 * depth,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(borderRadius),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.center,
            colors: [
              Colors.white.withValues(alpha: 0.08),
              Colors.transparent,
            ],
          ),
        ),
        child: child,
      ),
    );
  }
}

/// Interactive 3D Claymorphism button with physical press-down bounce.
class ClayButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final Color color;
  final Color? deepColor;
  final Color foregroundColor;
  final double borderRadius;
  final double height;

  const ClayButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.color = AppTheme.royalGold,
    this.deepColor,
    this.foregroundColor = const Color(0xFF1D1300),
    this.borderRadius = 20,
    this.height = 56,
  });

  @override
  State<ClayButton> createState() => _ClayButtonState();
}

class _ClayButtonState extends State<ClayButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final base = enabled ? widget.color : const Color(0xFF2B324B);
    final deep = enabled
        ? (widget.deepColor ?? Color.lerp(base, Colors.black, 0.28)!)
        : const Color(0xFF1E2336);
    final fg = enabled ? widget.foregroundColor : AppTheme.textSecondary;

    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      onTap: widget.onPressed,
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          height: widget.height,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(base, Colors.white, 0.22)!,
                base,
                deep,
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: enabled ? 0.34 : 0.08),
              width: 1.3,
            ),
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: base.withValues(alpha: _pressed ? 0.16 : 0.36),
                      offset: Offset(0, _pressed ? 4 : 9),
                      blurRadius: _pressed ? 10 : 20,
                    ),
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.45),
                      offset: Offset(0, _pressed ? 3 : 8),
                      blurRadius: _pressed ? 8 : 16,
                    ),
                  ]
                : null,
          ),
          child: DefaultTextStyle.merge(
            style: TextStyle(
              color: fg,
              fontSize: 16,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.2,
            ),
            child: IconTheme.merge(
              data: IconThemeData(color: fg, size: 22),
              child: Center(child: widget.child),
            ),
          ),
        ),
      ),
    );
  }
}

/// Recessed clay well for inputs, QR frames, or inner status panels.
class ClayWell extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? accentColor;

  const ClayWell({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.borderRadius = 18,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: const Color(0xFF111525),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: (accentColor ?? Colors.white).withValues(
            alpha: accentColor != null ? 0.35 : 0.08,
          ),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            offset: const Offset(2, 4),
            blurRadius: 10,
          ),
        ],
      ),
      child: child,
    );
  }
}
