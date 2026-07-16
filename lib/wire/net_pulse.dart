import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';

// ============================================================
// NET PULSE — connectivity + real-reachability probe
// ============================================================
// `checkReach` verifies BOTH that the OS reports an active interface
// AND that DNS actually resolves a well-known host. This catches
// captive portals, throttled mobile data and stalled Wi-Fi.
//
// VPN, bluetooth and other exotic transport types count as online —
// see gray_part_pitfalls.md §3.
// ============================================================

const Set<ConnectivityResult> _activeAdapters = <ConnectivityResult>{
  ConnectivityResult.wifi,
  ConnectivityResult.mobile,
  ConnectivityResult.ethernet,
  ConnectivityResult.vpn,
  ConnectivityResult.bluetooth,
  ConnectivityResult.other,
};

class NetPulse {
  NetPulse({Connectivity? plugin}) : _plugin = plugin ?? Connectivity();

  final Connectivity _plugin;

  /// True when there is at least one active adapter AND DNS resolves.
  /// Timeout raised to 7 s per gray_part_pitfalls.md §3 (VPN latency).
  Future<bool> checkReach() async {
    final List<ConnectivityResult> states = await _plugin.checkConnectivity();
    final bool hasAdapter = states.any(_activeAdapters.contains);
    if (!hasAdapter) return false;

    try {
      final List<InternetAddress> probe = await InternetAddress
          .lookup('cloudflare.com')
          .timeout(const Duration(seconds: 7));
      return probe.isNotEmpty && probe.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Stream<List<ConnectivityResult>> get changes =>
      _plugin.onConnectivityChanged;
}
