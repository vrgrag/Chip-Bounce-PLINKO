import 'package:flutter/material.dart';

// ============================================================
// CHIP GLOW BUTTON — the shell-wide pill button
// ============================================================
// The same widget is used for BOTH primary and secondary actions
// (Accept / Skip / Retry). Per gray_part_pitfalls.md §12 the "Skip"
// on the push-invite screen MUST render as a real gradient button
// with the same tap-target size as Accept; the visual weight
// difference comes from the color scheme (`tone`), never from
// low-contrast opacity tricks.
//
// The label style pins `height: 1.0` + `CrossAxisAlignment.center`
// per pitfalls.md §13 to eliminate the baseline drift bug that
// makes labels look tilted in horizontal buttons.
// ============================================================

enum ChipButtonTone { primary, secondary }

class ChipGlowButton extends StatefulWidget {
  const ChipGlowButton({
    super.key,
    required this.label,
    required this.onTap,
    this.tone = ChipButtonTone.primary,
    this.compact = false,
    this.width,
  });

  final String label;
  final VoidCallback onTap;
  final ChipButtonTone tone;
  final bool compact;
  final double? width;

  @override
  State<ChipGlowButton> createState() => _ChipGlowButtonState();
}

class _ChipGlowButtonState extends State<ChipGlowButton> {
  double _scale = 1.0;

  static const List<Color> _primaryGradient = <Color>[
    Color(0xFF00E5FF),
    Color(0xFF9B5CFF),
  ];

  static const List<Color> _secondaryGradient = <Color>[
    Color(0xFF4A2E7F),
    Color(0xFF1B2350),
  ];

  @override
  Widget build(BuildContext context) {
    final bool primary = widget.tone == ChipButtonTone.primary;
    final List<Color> gradient =
        primary ? _primaryGradient : _secondaryGradient;
    final Color glow =
        primary ? const Color(0xFF00E5FF) : const Color(0xFF9B5CFF);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _scale = 0.96),
      onTapCancel: () => setState(() => _scale = 1.0),
      onTapUp: (_) {
        setState(() => _scale = 1.0);
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 80),
        child: Container(
          width: widget.width,
          height: widget.compact ? 46 : 54,
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(horizontal: widget.compact ? 22 : 28),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: gradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.65),
              width: 1.4,
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: glow.withValues(alpha: primary ? 0.55 : 0.35),
                blurRadius: primary ? 22 : 14,
                spreadRadius: primary ? 1 : 0,
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                offset: const Offset(0, 4),
                blurRadius: 8,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Flexible(
                child: Text(
                  widget.label,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: widget.compact ? 15 : 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    height: 1.0,
                    shadows: const <Shadow>[
                      Shadow(
                        color: Color(0x99000000),
                        offset: Offset(0, 2),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
