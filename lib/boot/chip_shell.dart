import 'package:flutter/material.dart';

import '../env/chip_facade.dart';
import '../theme/app_theme.dart';
import '../wire/attribution_relay.dart';
import '../wire/chip_vault.dart';
import '../wire/gate_api.dart';
import '../wire/net_pulse.dart';
import '../wire/push_bureau.dart';
import 'boot_router.dart';

// ============================================================
// CHIP SHELL — root MaterialApp
// ============================================================
// Owns the long-lived wires and hands them to BootRouter. The
// MaterialApp title is intentionally sourced from `ChipFacade` so
// it stays in sync with the store listing and Android `android:label`.
// ============================================================

class ChipShell extends StatelessWidget {
  const ChipShell({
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
  Widget build(BuildContext context) {
    return MaterialApp(
      title: ChipFacade.displayName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: BootRouter(
        vault: vault,
        netPulse: netPulse,
        attribution: attribution,
        gateApi: gateApi,
        pushBureau: pushBureau,
      ),
      builder: (BuildContext context, Widget? child) {
        // Clamp text scale — a device with 200% font scaling would
        // otherwise burst button rows in landscape.
        final MediaQueryData mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(
            textScaler: mq.textScaler.clamp(
              minScaleFactor: 0.9,
              maxScaleFactor: 1.15,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
