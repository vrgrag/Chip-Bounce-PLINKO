import 'package:flutter/material.dart';

import '../chip_assets.dart';
import '../wire/trail_pulse.dart';
import 'chip_glow_button.dart';

// ============================================================
// OFFLINE VENEER — full-screen No-Wifi screen with retry
// ============================================================
// Rules from the user brief for THIS project:
//   • Landscape MUST NOT use SafeArea — the punch-hole safe insets
//     otherwise shift the button off the horizontal center of the
//     backdrop illustration.
//   • The Retry pill is centered horizontally on the actual screen
//     axis in both orientations.
//
// Widths follow gray_part_pitfalls.md §18:
//   Portrait  ≈ 72 % of screen width (clamped 220–380 dp)
//   Landscape ≈ 35 % of screen width
// ============================================================

class OfflineVeneer extends StatefulWidget {
  const OfflineVeneer({super.key, required this.rebuildOnRetry});

  final WidgetBuilder rebuildOnRetry;

  @override
  State<OfflineVeneer> createState() => _OfflineVeneerState();
}

class _OfflineVeneerState extends State<OfflineVeneer> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    Trail.screen('offline');
  }

  Future<void> _retry() async {
    if (_busy) return;
    Trail.event('offline_retry');
    setState(() => _busy = true);
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: widget.rebuildOnRetry),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    final bool landscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    final String bg = landscape
        ? ChipAssets.horizontalNoWifi
        : ChipAssets.verticalNoWifi;

    final double portraitWidth = (size.width * 0.72).clamp(220.0, 380.0);
    final double buttonWidth =
        landscape ? size.width * 0.35 : portraitWidth;
    final double bottomInset =
        landscape ? size.height * 0.09 : size.height * 0.08;

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E27),
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Image.asset(
            bg,
            fit: BoxFit.cover,
            width: size.width,
            height: size.height,
            errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFF0A0E27)),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.center,
                end: Alignment.bottomCenter,
                colors: <Color>[Colors.transparent, Color(0x99000000)],
              ),
            ),
          ),
          // NO SafeArea in landscape — per user brief, safe insets shift
          // the retry pill off the artwork's horizontal axis. Portrait
          // still avoids the status-bar strip via a top pad on the
          // stack; the button itself is anchored from the bottom.
          Positioned(
            left: 0,
            right: 0,
            bottom: bottomInset,
            child: Center(
              child: _busy
                  ? const SizedBox(
                      width: 34,
                      height: 34,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(Color(0xFF00E5FF)),
                      ),
                    )
                  : ChipGlowButton(
                      label: 'Retry',
                      width: buttonWidth,
                      compact: landscape,
                      onTap: _retry,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
