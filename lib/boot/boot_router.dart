import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../chip_assets.dart';
import '../kernel/gate_verdict.dart';
import '../kernel/run_mode.dart';
import '../screens/home_screen.dart';
import '../services/storage_service.dart';
import '../veneer/offline_veneer.dart';
import '../veneer/push_invite_veneer.dart';
import '../veneer/web_veneer.dart';
import '../wire/attribution_relay.dart';
import '../wire/chip_vault.dart';
import '../wire/gate_api.dart';
import '../wire/net_pulse.dart';
import '../wire/push_bureau.dart';
import '../wire/trail_pulse.dart';

// ============================================================
// BOOT ROUTER — loading screen + gray/native decision engine
// ============================================================
// Direct implementation of the state machine in
// .cursor/rules/android_gray_guide.md §"Gray Flow State Machine".
// Read that section before altering any branch — the tree is
// intentionally strict.
//
// FIRST-LAUNCH INVARIANT (android_gray_guide.md §"First-Launch UX
// Contract"): if the device is offline on the FIRST launch (OneLink
// install with Wi-Fi off), _firstRun() short-circuits into offline
// BEFORE the AttributionRelay is ignited. Retry rebuilds the full
// pipeline from BootRouter.initState.
// ============================================================

class BootRouter extends StatefulWidget {
  const BootRouter({
    super.key,
    required this.vault,
    required this.netPulse,
    required this.attribution,
    required this.gateApi,
    required this.pushBureau,
  });

  final ChipVault vault;
  final NetPulse netPulse;
  final AttributionRelay attribution;
  final GateApi gateApi;
  final PushBureau pushBureau;

  @override
  State<BootRouter> createState() => _BootRouterState();
}

class _BootRouterState extends State<BootRouter>
    with SingleTickerProviderStateMixin {
  double _progress = 0.05;
  bool _routed = false;
  late final AnimationController _dots;

  @override
  void initState() {
    super.initState();
    _dots = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
    widget.pushBureau.onTokenRotated = _repostToken;
    Trail.screen('loading');
    _drive();
  }

  // ── Debug helpers ──────────────────────────────────────────
  static void _dbg(String msg) {
    if (kDebugMode) debugPrint('[BootRouter] $msg');
  }

  @override
  void dispose() {
    widget.pushBureau.onTokenRotated = null;
    _dots.dispose();
    super.dispose();
  }

  void _bump(double value) {
    if (mounted) setState(() => _progress = value);
  }

  Future<void> _drive() async {
    await widget.pushBureau.ignite();
    _bump(0.2);

    // In debug builds, always reset the stored run mode so we go
    // through the full gate flow on every launch — avoids the
    // "stuck on native after first test" problem without clearing
    // app data manually.
    if (kDebugMode) {
      await widget.vault.writeMode(RunMode.pristine);
    }

    final RunMode mode = widget.vault.readMode();
    _dbg('stored mode = ${mode.name}');

    switch (mode) {
      case RunMode.native:
        await _launchNative(initialBump: 0.4);
        break;
      case RunMode.web:
        await _resumeWeb();
        break;
      case RunMode.pristine:
        await _firstRun();
        break;
    }
  }

  Future<void> _firstRun() async {
    _dbg('_firstRun: checking network…');
    if (!await widget.netPulse.checkReach()) {
      _dbg('_firstRun: no network → offline');
      _swapOffline();
      return;
    }
    _bump(0.4);
    _dbg('_firstRun: online — launching attribution…');

    await widget.attribution.launch();
    await Future.wait<void>(<Future<void>>[
      widget.attribution.awaitInstallData(),
      widget.attribution.awaitDeepLink(),
    ]);
    _bump(0.7);
    _dbg('_firstRun: attribution done — asking gate…');

    final GateVerdict verdict = await _askGate();
    _dbg('_firstRun: verdict approved=${verdict.approved} '
        'link=${verdict.link} note=${verdict.note}');

    if (verdict.approved && verdict.hasLink) {
      await widget.vault.writeMode(RunMode.web);
      _bump(1.0);
      await _settle();
      _goWeb(verdict.link!);
    } else {
      _dbg('_firstRun: gate denied → native game');
      await widget.vault.writeMode(RunMode.native);
      await _launchNative(initialBump: 0.85);
    }
  }

  Future<void> _resumeWeb() async {
    if (!await widget.netPulse.checkReach()) {
      _bump(1.0);
      _swapOffline();
      return;
    }
    _bump(0.4);

    // Pending push link wins over everything else.
    final String? pending = await widget.vault.takePendingLink();
    if (pending != null) {
      Trail.event('route_push_link');
      _bump(1.0);
      await _settle();
      _goWeb(pending);
      return;
    }

    final String? cached = await widget.vault.readCachedLink();

    await widget.attribution.launch();
    await Future.wait<void>(<Future<void>>[
      widget.attribution.awaitInstallData(seconds: 10),
      widget.attribution.awaitDeepLink(),
    ]);
    _bump(0.7);

    final GateVerdict verdict = await _askGate();
    _bump(1.0);
    await _settle();

    if (verdict.approved && verdict.hasLink) {
      _goWeb(verdict.link!);
    } else if (cached != null) {
      Trail.event('route_cached_link');
      _goWeb(cached);
    } else {
      _swapOffline();
    }
  }

  Future<GateVerdict> _askGate() async {
    final String locale = Platform.localeName.replaceAll('-', '_');
    final Map<String, dynamic> body = await widget.attribution.buildGateBody(
      locale: locale,
      pushToken: widget.pushBureau.token,
    );
    Trail.identify(
      body['af_id']?.toString(),
      tags: <String, String>{
        'af_status': body['af_status']?.toString() ?? '',
        'media_source': body['media_source']?.toString() ?? '',
        'campaign': body['campaign']?.toString() ?? '',
        'os': body['os']?.toString() ?? '',
        'locale': body['locale']?.toString() ?? '',
      },
    );
    return widget.gateApi.ask(body);
  }

  void _repostToken(String token) async {
    final String locale = Platform.localeName.replaceAll('-', '_');
    final Map<String, dynamic> body = await widget.attribution.buildGateBody(
      locale: locale,
      pushToken: token,
    );
    widget.gateApi.ask(body);
  }

  Future<void> _settle() =>
      Future<void>.delayed(const Duration(milliseconds: 320));

  // ── Routing helpers ──

  Future<void> _launchNative({required double initialBump}) async {
    Trail.tag('run_mode', 'native');
    Trail.event('route_native');
    _bump(initialBump);

    // The game is portrait-only.
    await SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    // Make sure storage is ready before the game screens read it.
    await StorageService.init();
    _bump(1.0);
    await _settle();
    if (_routed || !mounted) return;
    _routed = true;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const HomeScreen()),
    );
  }

  void _goWeb(String link) {
    if (_routed || !mounted) return;
    _routed = true;
    Trail.tag('run_mode', 'web');
    Trail.event('route_web');
    if (widget.vault.shouldOfferInvite()) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => PushInviteVeneer(
            vault: widget.vault,
            pushBureau: widget.pushBureau,
            netPulse: widget.netPulse,
            contentLink: link,
          ),
        ),
      );
    } else {
      Trail.tag(
        'notif_permission',
        widget.vault.isPushAccepted()
            ? 'granted'
            : widget.vault.isPushOsBlocked()
                ? 'os_denied'
                : 'snoozed',
      );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => WebVeneer(
            link: link,
            vault: widget.vault,
            pushBureau: widget.pushBureau,
            netPulse: widget.netPulse,
          ),
        ),
      );
    }
  }

  void _swapOffline() {
    if (_routed || !mounted) return;
    _routed = true;
    Trail.event('route_offline');
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => OfflineVeneer(
          rebuildOnRetry: (_) => BootRouter(
            vault: widget.vault,
            netPulse: widget.netPulse,
            attribution: widget.attribution,
            gateApi: widget.gateApi,
            pushBureau: widget.pushBureau,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool landscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    final String bg = landscape
        ? ChipAssets.horizontalLoading
        : ChipAssets.verticalLoading;

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E27),
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Image.asset(
            bg,
            fit: BoxFit.cover,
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
          SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                landscape ? MediaQuery.of(context).size.width * 0.18 : 30,
                0,
                landscape ? MediaQuery.of(context).size.width * 0.18 : 30,
                landscape ? 32 : 46,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  AnimatedBuilder(
                    animation: _dots,
                    builder: (BuildContext context, _) {
                      final int n = (_dots.value * 4).floor() % 4;
                      return Text(
                        'Loading${'.' * n}',
                        style: const TextStyle(
                          color: Color(0xFFEAF0FF),
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.6,
                          shadows: <Shadow>[
                            Shadow(
                              color: Color(0x99000000),
                              blurRadius: 6,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                  _NeonProgressTrack(value: _progress),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NeonProgressTrack extends StatelessWidget {
  const _NeonProgressTrack({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints c) {
        return Container(
          height: 22,
          decoration: BoxDecoration(
            color: const Color(0x55000000),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFF9B5CFF).withValues(alpha: 0.75),
              width: 1.4,
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: const Color(0xFF9B5CFF).withValues(alpha: 0.35),
                blurRadius: 18,
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOut,
                  width: (c.maxWidth - 6) * value.clamp(0.0, 1.0),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: <Color>[
                        Color(0xFF00E5FF),
                        Color(0xFF9B5CFF),
                        Color(0xFFFF3DAE),
                      ],
                    ),
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
