import 'dart:async';
import 'dart:ui';

import 'package:clarity_flutter/clarity_flutter.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'boot/chip_shell.dart';
import 'env/pulse_env.dart';
import 'wire/agent_forge.dart';
import 'wire/attribution_relay.dart';
import 'wire/chip_vault.dart';
import 'wire/gate_api.dart';
import 'wire/net_pulse.dart';
import 'wire/push_bureau.dart';
import 'wire/trail_pulse.dart';

// ============================================================
// main.dart — bootstrap
// ============================================================
// Wiring order (do NOT change without reading the gray guide):
//   1. WidgetsFlutterBinding + error handlers.
//   2. Firebase + AppCheck — wrapped in try/catch. The app must
//      still boot without google-services.json (gray falls back
//      to the native game).
//   3. Orientation whitelist — all four are enabled so loading /
//      WebView / no-wifi / notifications screens rotate freely.
//      The native game re-locks to portrait in BootRouter.
//   4. System-UI overlay style — status bar transparent + light
//      icons; the loading artwork goes edge-to-edge.
//   5. chipHttp.prime() — forges the device UA BEFORE any wire
//      starts making HTTP calls.
//   6. ChipVault.hydrate() — reads SharedPreferences into memory
//      so BootRouter's first frame can inspect state synchronously.
//   7. Wires are constructed but not `launch()`-ed here; ignition
//      happens inside BootRouter after the UI is up.
//
// If the manager provided the Clarity project id later, populate
// `lib/env/pulse_env.dart` — no other change needed here.
// ============================================================

void _wireErrorHandlers() {
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    if (kDebugMode) debugPrint('FlutterError: ${details.exception}');
  };

  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    if (kDebugMode) debugPrint('PlatformError: $error\n$stack');
    // Swallow uncaught async errors so a non-fatal issue never kills
    // the process — important for store moderation.
    return true;
  };
}

Future<void> main() async {
  await runZonedGuarded<Future<void>>(() async {
    WidgetsFlutterBinding.ensureInitialized();
    _wireErrorHandlers();

    // Firebase + App Check — optional until credentials land.
    try {
      await Firebase.initializeApp();
      await FirebaseAppCheck.instance.activate(
        providerAndroid: kDebugMode
            ? const AndroidDebugProvider()
            : const AndroidPlayIntegrityProvider(),
      );
    } catch (_) {}

    await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Color(0xFF0A0E27),
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );

    await chipHttp.prime();

    final ChipVault vault = ChipVault();
    await vault.hydrate();

    final NetPulse netPulse = NetPulse();
    final AttributionRelay attribution = AttributionRelay();
    final GateApi gateApi = GateApi(vault);
    final PushBureau pushBureau = PushBureau(vault);

    final Widget shell = ChipShell(
      vault: vault,
      netPulse: netPulse,
      attribution: attribution,
      gateApi: gateApi,
      pushBureau: pushBureau,
    );

    // Only wrap in ClarityWidget when a project id is present —
    // ClarityWidget with an empty id would upload no-op sessions
    // that pollute the dashboard when the id lands later.
    if (kClarityProjectId.isEmpty) {
      runApp(shell);
    } else {
      runApp(ClarityWidget(clarityConfig: Trail.config, app: shell));
    }
  }, (Object error, StackTrace stack) {
    if (kDebugMode) debugPrint('Zoned error: $error\n$stack');
  });
}
