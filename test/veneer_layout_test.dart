// ============================================================
// veneer_layout_test.dart
// ============================================================
// Verifies the button placement rules the user explicitly called
// out for OfflineVeneer and PushInviteVeneer:
//   • Buttons are horizontally centered on the physical screen axis
//     (NOT on a SafeArea-shifted axis).
//   • Landscape does NOT wrap the buttons in SafeArea.
//   • Both push-invite buttons (Accept + Skip) are real
//     ChipGlowButton instances.
//   • Buttons fit inside the visible screen (no vertical overflow).
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:chip_bounce_arena/veneer/chip_glow_button.dart';
import 'package:chip_bounce_arena/veneer/offline_veneer.dart';
import 'package:chip_bounce_arena/veneer/push_invite_veneer.dart';
import 'package:chip_bounce_arena/wire/chip_vault.dart';
import 'package:chip_bounce_arena/wire/net_pulse.dart';
import 'package:chip_bounce_arena/wire/push_bureau.dart';

const Size _portraitSize = Size(1080, 2400);
const Size _landscapeSize = Size(2400, 1080);

Future<void> _pumpAt(WidgetTester tester, Widget widget, Size size,
    {EdgeInsets safeInsets = EdgeInsets.zero}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: MediaQuery(
        data: MediaQueryData(
          size: size,
          padding: safeInsets,
          viewPadding: safeInsets,
        ),
        child: widget,
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 50));
}

Widget _dummyRetry(BuildContext _) => const SizedBox();

void main() {
  group('OfflineVeneer', () {
    testWidgets('portrait — retry button horizontally centered',
        (WidgetTester tester) async {
      await _pumpAt(
        tester,
        OfflineVeneer(rebuildOnRetry: _dummyRetry),
        _portraitSize,
        safeInsets: const EdgeInsets.only(top: 80, bottom: 40),
      );

      final Finder btn = find.byType(ChipGlowButton);
      expect(btn, findsOneWidget);
      final Rect rect = tester.getRect(btn);
      final double centerX = (rect.left + rect.right) / 2;
      expect(
        (centerX - _portraitSize.width / 2).abs() < 1.0,
        isTrue,
        reason: 'Retry button not horizontally centered (center=$centerX)',
      );
      expect(rect.bottom, lessThan(_portraitSize.height),
          reason: 'Retry button clipped off bottom');
    });

    testWidgets('landscape — safe insets do NOT shift button off center',
        (WidgetTester tester) async {
      // Simulate a wide right-notch (typical Android landscape punch-hole).
      await _pumpAt(
        tester,
        OfflineVeneer(rebuildOnRetry: _dummyRetry),
        _landscapeSize,
        safeInsets: const EdgeInsets.fromLTRB(0, 0, 120, 30),
      );

      final Rect rect = tester.getRect(find.byType(ChipGlowButton));
      final double centerX = (rect.left + rect.right) / 2;
      expect(
        (centerX - _landscapeSize.width / 2).abs() < 1.0,
        isTrue,
        reason:
            'Landscape button center=$centerX drifted from screen center '
            '${_landscapeSize.width / 2} — SafeArea probably leaked in',
      );
      expect(rect.bottom, lessThan(_landscapeSize.height));
    });
  });

  group('PushInviteVeneer', () {
    testWidgets('portrait — both buttons centered & visible',
        (WidgetTester tester) async {
      final ChipVault vault = ChipVault();
      // Bypass hydrate — test-only mock is fine because the veneer only
      // touches the vault when the user taps Skip / Accept.
      await _pumpAt(
        tester,
        PushInviteVeneer(
          vault: vault,
          pushBureau: PushBureau(vault),
          netPulse: NetPulse(),
          contentLink: 'https://example.com',
        ),
        _portraitSize,
        safeInsets: const EdgeInsets.only(top: 80, bottom: 40),
      );

      final Finder btns = find.byType(ChipGlowButton);
      expect(btns, findsNWidgets(2));

      for (final Element e in btns.evaluate()) {
        final Rect r = tester.getRect(find.byWidget(e.widget));
        final double centerX = (r.left + r.right) / 2;
        expect(
          (centerX - _portraitSize.width / 2).abs() < 1.0,
          isTrue,
          reason: 'Portrait invite button off center (x=$centerX)',
        );
        expect(r.bottom, lessThan(_portraitSize.height),
            reason: 'Button clipped off bottom');
      }
    });

    testWidgets('landscape — safe insets do NOT shift buttons',
        (WidgetTester tester) async {
      final ChipVault vault = ChipVault();
      await _pumpAt(
        tester,
        PushInviteVeneer(
          vault: vault,
          pushBureau: PushBureau(vault),
          netPulse: NetPulse(),
          contentLink: 'https://example.com',
        ),
        _landscapeSize,
        // Left punch-hole + bottom nav gesture bar.
        safeInsets: const EdgeInsets.fromLTRB(120, 0, 0, 30),
      );

      final Finder btns = find.byType(ChipGlowButton);
      expect(btns, findsNWidgets(2));

      for (final Element e in btns.evaluate()) {
        final Rect r = tester.getRect(find.byWidget(e.widget));
        final double centerX = (r.left + r.right) / 2;
        expect(
          (centerX - _landscapeSize.width / 2).abs() < 1.0,
          isTrue,
          reason:
              'Landscape invite button center=$centerX drifted from screen '
              'center ${_landscapeSize.width / 2}',
        );
        expect(r.bottom, lessThan(_landscapeSize.height),
            reason: 'Landscape button below fold');
      }
    });

    testWidgets('Accept and Skip use different tones — same size',
        (WidgetTester tester) async {
      final ChipVault vault = ChipVault();
      await _pumpAt(
        tester,
        PushInviteVeneer(
          vault: vault,
          pushBureau: PushBureau(vault),
          netPulse: NetPulse(),
          contentLink: 'https://example.com',
        ),
        _portraitSize,
      );

      final List<Element> elements =
          find.byType(ChipGlowButton).evaluate().toList();
      final ChipGlowButton accept = elements[0].widget as ChipGlowButton;
      final ChipGlowButton skip = elements[1].widget as ChipGlowButton;

      expect(accept.tone, ChipButtonTone.primary);
      expect(skip.tone, ChipButtonTone.secondary);

      final Rect acceptRect = tester.getRect(find.byWidget(accept));
      final Rect skipRect = tester.getRect(find.byWidget(skip));
      expect(acceptRect.width, closeTo(skipRect.width, 0.5),
          reason: 'Accept & Skip must share the same width — parity rule');
      expect(acceptRect.height, closeTo(skipRect.height, 0.5),
          reason: 'Accept & Skip must share the same height');
    });
  });
}
