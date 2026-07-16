import 'package:flutter/material.dart';

import '../chip_assets.dart';
import '../env/chip_facade.dart';
import '../wire/chip_vault.dart';
import '../wire/net_pulse.dart';
import '../wire/push_bureau.dart';
import '../wire/trail_pulse.dart';
import 'chip_glow_button.dart';
import 'web_veneer.dart';

// ============================================================
// PUSH INVITE VENEER — shown once before the WebView
// ============================================================
// Per user brief for THIS project:
//   • BOTH Accept and Skip are real gradient buttons
//     (see gray_part_pitfalls.md §12). Skip uses the "secondary"
//     tone — same size + same corner radius as Accept, tighter
//     contrast comes from the color scheme, not from low-opacity
//     text.
//   • Landscape does NOT wrap the buttons in a SafeArea — the
//     screen must stay centered on the artwork axis regardless of
//     side notches / punch-hole cutouts.
//   • Buttons are horizontally centered in both orientations.
// ============================================================

class PushInviteVeneer extends StatefulWidget {
  const PushInviteVeneer({
    super.key,
    required this.vault,
    required this.pushBureau,
    required this.netPulse,
    required this.contentLink,
  });

  final ChipVault vault;
  final PushBureau pushBureau;
  final NetPulse netPulse;
  final String contentLink;

  @override
  State<PushInviteVeneer> createState() => _PushInviteVeneerState();
}

class _PushInviteVeneerState extends State<PushInviteVeneer> {
  @override
  void initState() {
    super.initState();
    Trail.screen('push_invite');
  }

  Future<void> _accept() async {
    Trail.event('push_invite_accept');
    final bool granted = await widget.pushBureau.askPermission();
    Trail.tag('notif_permission', granted ? 'granted' : 'denied');
    Trail.event(granted ? 'push_granted' : 'push_denied');
    if (!granted) {
      await widget.vault.writeInviteSnooze(_cooldownTarget());
    }
    if (mounted) _forward();
  }

  Future<void> _skip() async {
    Trail.event('push_invite_skip');
    Trail.tag('notif_permission', 'skipped');
    await widget.vault.writeInviteSnooze(_cooldownTarget());
    if (mounted) _forward();
  }

  int _cooldownTarget() =>
      DateTime.now().millisecondsSinceEpoch ~/ 1000 +
      ChipFacade.pushInviteCooldown;

  void _forward() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => WebVeneer(
          link: widget.contentLink,
          vault: widget.vault,
          pushBureau: widget.pushBureau,
          netPulse: widget.netPulse,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    final bool landscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    final String bg = landscape
        ? ChipAssets.horizontalNotifications
        : ChipAssets.verticalNotifications;

    final double buttonWidth = landscape
        ? size.width * 0.36
        : (size.width * 0.74).clamp(240.0, 380.0);
    final double bottomInset =
        landscape ? size.height * 0.09 : size.height * 0.09;

    final Widget stack = Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        ChipGlowButton(
          label: 'Accept',
          width: buttonWidth,
          compact: landscape,
          onTap: _accept,
        ),
        SizedBox(height: landscape ? 10 : 14),
        ChipGlowButton(
          label: 'Skip',
          tone: ChipButtonTone.secondary,
          width: buttonWidth,
          compact: landscape,
          onTap: _skip,
        ),
      ],
    );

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
                colors: <Color>[Colors.transparent, Color(0x88000000)],
              ),
            ),
          ),
          // NO SafeArea in landscape — see file header. Portrait's status
          // bar is transparent so a tiny extra top spacing is fine.
          Positioned(
            left: 0,
            right: 0,
            bottom: bottomInset,
            child: Center(child: stack),
          ),
        ],
      ),
    );
  }
}
