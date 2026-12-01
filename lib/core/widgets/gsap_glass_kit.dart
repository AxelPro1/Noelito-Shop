// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_tokens.dart';

/// Superficie con iluminación superior de estudio y borde metálico de 1px
class GlassSurface extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final BorderRadius borderRadius;
  final Color tintColor;
  final Color? glowColor;

  const GlassSurface({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius = AppTokens.radiusCard,
    this.tintColor = AppTokens.cardSurface,
    this.glowColor,
  });

  @override
  Widget build(BuildContext context) {
    final Color borderColor = glowColor != null
        ? glowColor!.withValues(alpha: 0.65)
        : AppTokens.borderSubtle;

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(tintColor, Colors.white, 0.055) ?? tintColor,
            tintColor,
          ],
        ),
        border: Border.all(color: borderColor, width: 1.0),
        boxShadow: [
          if (glowColor != null)
            BoxShadow(
              color: glowColor!.withValues(alpha: 0.16),
              blurRadius: 20,
              spreadRadius: -4,
            ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.36),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
      ),
    );
  }
}

/// Botón circular táctil con estética técnica de alto contraste
class EditorialCircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final double iconSize;
  final bool showNotificationDot;
  final Color backgroundColor;
  final Color iconColor;

  const EditorialCircleButton({
    super.key,
    required this.icon,
    this.onTap,
    this.size = 44.0,
    this.iconSize = 18.0,
    this.showNotificationDot = false,
    this.backgroundColor = AppTokens.creamSurface,
    this.iconColor = AppTokens.textDark,
  });

  @override
  Widget build(BuildContext context) {
    return GsapPressable(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: backgroundColor,
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.16),
                width: 1.0,
              ),
            ),
            child: Icon(icon, color: iconColor, size: iconSize),
          ),
          if (showNotificationDot)
            Positioned(
              right: 0,
              top: 0,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: AppTokens.voltAccent,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppTokens.obsidianCanvas,
                    width: 1.8,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class AmbientKineticBackground extends StatelessWidget {
  final Widget child;
  const AmbientKineticBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(color: AppTokens.obsidianCanvas, child: child);
  }
}

class GsapReveal extends StatelessWidget {
  final Widget child;
  final int staggerIndex;
  final double offsetY;

  const GsapReveal({
    super.key,
    required this.child,
    this.staggerIndex = 0,
    this.offsetY = 0.0,
  });

  @override
  Widget build(BuildContext context) => child;
}

class GsapPressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;

  const GsapPressable({super.key, required this.child, this.onTap});

  @override
  State<GsapPressable> createState() => _GsapPressableState();
}

class _GsapPressableState extends State<GsapPressable> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onTap?.call();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: AppTokens.gsapPower3Out,
        child: widget.child,
      ),
    );
  }
}
