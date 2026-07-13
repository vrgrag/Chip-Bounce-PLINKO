import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Full-screen animated dark background that pulses subtle neon dots.
class AnimatedNeonBackground extends StatefulWidget {
  final Widget child;
  final String? assetImage;
  const AnimatedNeonBackground({super.key, required this.child, this.assetImage});

  @override
  State<AnimatedNeonBackground> createState() => _AnimatedNeonBackgroundState();
}

class _AnimatedNeonBackgroundState extends State<AnimatedNeonBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(seconds: 8))
      ..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Container(
          decoration: const BoxDecoration(gradient: AppColors.bgGradient),
        ),
        if (widget.assetImage != null)
          Positioned.fill(
            child: Image.asset(
              widget.assetImage!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        AnimatedBuilder(
          animation: _c,
          builder: (context, _) => CustomPaint(
            painter: _StarsPainter(_c.value),
            size: Size.infinite,
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _StarsPainter extends CustomPainter {
  final double t;
  _StarsPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(42);
    for (int i = 0; i < 45; i++) {
      final x = rnd.nextDouble() * size.width;
      final y = rnd.nextDouble() * size.height;
      final baseR = rnd.nextDouble() * 1.6 + 0.4;
      final phase = rnd.nextDouble();
      final flicker =
          0.55 + 0.45 * math.sin((t + phase) * math.pi * 2);
      final color = i % 3 == 0
          ? AppColors.neonCyan
          : i % 3 == 1
              ? AppColors.neonPink
              : AppColors.neonPurple;
      final paint = Paint()
        ..color = color.withValues(alpha: 0.25 * flicker)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5);
      canvas.drawCircle(Offset(x, y), baseR * 2.8, paint);
      canvas.drawCircle(
        Offset(x, y),
        baseR,
        Paint()..color = color.withValues(alpha: 0.9 * flicker),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StarsPainter oldDelegate) =>
      oldDelegate.t != t;
}

/// Glowing neon button with press animation.
class NeonButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final Color color;
  final double height;
  final bool expanded;
  const NeonButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.color = AppColors.neonCyan,
    this.height = 58,
    this.expanded = true,
  });

  @override
  State<NeonButton> createState() => _NeonButtonState();
}

class _NeonButtonState extends State<NeonButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final child = AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      height: widget.height,
      padding: const EdgeInsets.symmetric(horizontal: 22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          colors: [
            AppColors.panel,
            widget.color.withValues(alpha: 0.20),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: widget.color.withValues(alpha: 0.7), width: 1.4),
        boxShadow: [
          BoxShadow(
            color: widget.color.withValues(alpha: _pressed ? 0.25 : 0.5),
            blurRadius: _pressed ? 8 : 22,
            spreadRadius: _pressed ? 0 : 1,
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: widget.expanded ? MainAxisSize.max : MainAxisSize.min,
        children: [
          if (widget.icon != null) ...[
            Icon(widget.icon, color: widget.color, size: 22),
            const SizedBox(width: 10),
          ],
          Flexible(
            child: Text(
              widget.label,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.1,
                shadows: [
                  Shadow(color: widget.color.withValues(alpha: 0.8), blurRadius: 12),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    return GestureDetector(
      onTapDown: widget.onTap == null ? null : (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: widget.expanded ? child : IntrinsicWidth(child: child),
    );
  }
}

/// Rounded translucent panel used across menus.
class NeonPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;
  const NeonPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.panel.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: (borderColor ?? AppColors.panelBorder).withValues(alpha: 0.9),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: (borderColor ?? AppColors.neonPurple).withValues(alpha: 0.25),
            blurRadius: 20,
            spreadRadius: 1,
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Animated "Loading" text with cycling dots.
class LoadingDotsText extends StatefulWidget {
  final TextStyle? style;
  const LoadingDotsText({super.key, this.style});

  @override
  State<LoadingDotsText> createState() => _LoadingDotsTextState();
}

class _LoadingDotsTextState extends State<LoadingDotsText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) {
        final dots = (_c.value * 4).floor() % 4;
        final text = 'Loading${'.' * dots}';
        return Text(
          text,
          style: widget.style ??
              const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.4,
              ),
        );
      },
    );
  }
}
