import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A neon glossy ball painted procedurally so its color is fully controllable.
class NeonBall extends StatelessWidget {
  final Color color;
  final double size;
  final bool glowing;
  const NeonBall({
    super.key,
    required this.color,
    required this.size,
    this.glowing = true,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _BallPainter(color: color, glow: glowing)),
    );
  }
}

class _BallPainter extends CustomPainter {
  final Color color;
  final bool glow;
  _BallPainter({required this.color, required this.glow});

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.min(size.width, size.height) / 2;
    final c = Offset(size.width / 2, size.height / 2);

    if (glow) {
      final glowPaint = Paint()
        ..color = color.withValues(alpha: 0.55)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.35);
      canvas.drawCircle(c, r * 0.95, glowPaint);
    }

    final base = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.35, -0.4),
        radius: 0.95,
        colors: [
          Color.lerp(color, Colors.white, 0.55)!,
          color,
          Color.lerp(color, Colors.black, 0.55)!,
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromCircle(center: c, radius: r * 0.92));
    canvas.drawCircle(c, r * 0.92, base);

    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.06
      ..color = Color.lerp(color, Colors.white, 0.4)!.withValues(alpha: 0.55);
    canvas.drawCircle(c, r * 0.88, rim);

    final highlightPath = Path()
      ..addOval(Rect.fromCenter(
        center: c.translate(-r * 0.28, -r * 0.32),
        width: r * 0.75,
        height: r * 0.42,
      ));
    canvas.drawPath(
      highlightPath,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.75)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.10),
    );

    canvas.drawCircle(
      c.translate(-r * 0.35, -r * 0.35),
      r * 0.12,
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );
  }

  @override
  bool shouldRepaint(covariant _BallPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.glow != glow;
}

/// Empty socket painted procedurally.
class SocketWidget extends StatelessWidget {
  final double size;
  final bool active;
  final bool showQuestionMark;
  const SocketWidget({
    super.key,
    required this.size,
    this.active = false,
    this.showQuestionMark = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _SocketPainter(active: active),
        child: showQuestionMark
            ? Center(
                child: Text(
                  '?',
                  style: TextStyle(
                    fontSize: size * 0.55,
                    fontWeight: FontWeight.w900,
                    color: active
                        ? Colors.white.withValues(alpha: 0.95)
                        : Colors.white.withValues(alpha: 0.6),
                    shadows: [
                      Shadow(
                        color: (active
                                ? const Color(0xFF00E5FF)
                                : const Color(0xFF9B5CFF))
                            .withValues(alpha: 0.9),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                ),
              )
            : const SizedBox.shrink(),
      ),
    );
  }
}

class _SocketPainter extends CustomPainter {
  final bool active;
  _SocketPainter({required this.active});

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.min(size.width, size.height) / 2;
    final c = Offset(size.width / 2, size.height / 2);

    final bg = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF141B3D),
          const Color(0xFF06081A),
        ],
      ).createShader(Rect.fromCircle(center: c, radius: r));
    canvas.drawCircle(c, r * 0.95, bg);

    final inner = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.08
      ..color = const Color(0xFF3E4CB1).withValues(alpha: 0.6);
    canvas.drawCircle(c, r * 0.75, inner);

    if (active) {
      final glow = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.14
        ..color = const Color(0xFF00E5FF)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.22);
      canvas.drawCircle(c, r * 0.85, glow);

      final ring = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.08
        ..color = const Color(0xFF00E5FF);
      canvas.drawCircle(c, r * 0.85, ring);
    } else {
      final outer = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.06
        ..color = const Color(0xFF3E4CB1).withValues(alpha: 0.35);
      canvas.drawCircle(c, r * 0.94, outer);
    }
  }

  @override
  bool shouldRepaint(covariant _SocketPainter oldDelegate) =>
      oldDelegate.active != active;
}
