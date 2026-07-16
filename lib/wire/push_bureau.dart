import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/painting.dart' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'agent_forge.dart';
import 'chip_vault.dart';

// ============================================================
// PUSH BUREAU — Firebase Messaging + local notification display
// ============================================================
// Cold-start taps (app was killed) SAVE the link so the shell opens
// it on next boot. Warm taps (background / foreground) deliver the
// link LIVE via [onLink] without persisting it — push links are
// one-time.
//
// The Android notification channel id MUST match the manifest
// meta-data `default_notification_channel_id`. The small icon is a
// dedicated flame drawable, distinct from the launcher icon.
// ============================================================

const String kBounceChannelId = 'chip_bounce_alerts';
const String kBounceChannelName = 'Bounce Updates';
const String _smallIcon = '@drawable/ic_notification';

// Orange tint applied to the flame icon in the notification shade.
// Matches the top gradient stop (#FB8C00) of the brand fire SVG.
// Android uses this colour to tint the monochrome icon silhouette.
const int _kIconColor = 0xFFFB8C00;

@pragma('vm:entry-point')
Future<void> _backgroundHandler(RemoteMessage message) async {
  // The OS renders background notifications; the tap is processed on
  // resume (warm) or boot (cold) — nothing to do in this isolate.
}

class PushBureau {
  PushBureau(this._vault);

  final ChipVault _vault;
  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  FirebaseMessaging? _fm;
  String? _token;
  bool _ready = false;

  /// Warm push link delivery — loaded straight into the WebView.
  void Function(String link)? onLink;

  /// Fired when FCM rotates the token — the shell re-posts to the gate.
  void Function(String token)? onTokenRotated;

  String? get token => _token;

  Future<void> ignite() async {
    if (_ready) return;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _fm = FirebaseMessaging.instance;
      FirebaseMessaging.onBackgroundMessage(_backgroundHandler);

      await _wireLocal();

      _token = await _fm!.getToken();
      _fm!.onTokenRefresh.listen((String t) {
        _token = t;
        onTokenRotated?.call(t);
      });

      FirebaseMessaging.onMessage.listen(_onForeground);
      FirebaseMessaging.onMessageOpenedApp.listen(_onWarmTap);

      final RemoteMessage? initial = await _fm!.getInitialMessage();
      if (initial != null) _onColdTap(initial);

      _ready = true;
    } catch (_) {
      // Firebase not yet configured — push stays dormant, app continues.
    }
  }

  Future<void> _wireLocal() async {
    const AndroidInitializationSettings android =
        AndroidInitializationSettings(_smallIcon);
    const DarwinInitializationSettings ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await _local.initialize(
      settings: const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse: (NotificationResponse r) {
        final String? payload = r.payload;
        if (payload == null || payload.isEmpty) return;
        try {
          final Map<String, dynamic> data =
              jsonDecode(payload) as Map<String, dynamic>;
          final String? link = data['url'] as String?;
          if (link != null && link.isNotEmpty) onLink?.call(link);
        } catch (_) {}
      },
    );

    if (Platform.isAndroid) {
      final AndroidFlutterLocalNotificationsPlugin? droid =
          _local.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await droid?.createNotificationChannel(
        const AndroidNotificationChannel(
          kBounceChannelId,
          kBounceChannelName,
          description: 'Live scores, rewards and offers',
          importance: Importance.high,
        ),
      );
    }
  }

  /// Asks for notification permission (Android 13+ system dialog).
  /// Marks the OS-denied flag so the invite screen never loops.
  Future<bool> askPermission() async {
    if (_fm == null) return false;
    final NotificationSettings settings = await _fm!.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    final AuthorizationStatus status = settings.authorizationStatus;
    final bool granted = status == AuthorizationStatus.authorized ||
        status == AuthorizationStatus.provisional;

    await _vault.markPushAccepted(granted);
    if (status == AuthorizationStatus.denied) {
      await _vault.markPushOsBlocked();
    }
    return granted;
  }

  void _onForeground(RemoteMessage message) async {
    final RemoteNotification? n = message.notification;
    if (n == null || !Platform.isAndroid) return;

    AndroidNotificationDetails? details;
    final String? imageUrl = n.android?.imageUrl;
    if (imageUrl != null && imageUrl.isNotEmpty) {
      final Uint8List? bytes = await _fetchImage(imageUrl);
      if (bytes != null) {
        details = AndroidNotificationDetails(
          kBounceChannelId,
          kBounceChannelName,
          importance: Importance.high,
          priority: Priority.high,
          icon: _smallIcon,
          color: const Color(_kIconColor),
          styleInformation: BigPictureStyleInformation(
            ByteArrayAndroidBitmap(bytes),
            largeIcon:
                const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
          ),
        );
      }
    }

    details ??= const AndroidNotificationDetails(
      kBounceChannelId,
      kBounceChannelName,
      importance: Importance.high,
      priority: Priority.high,
      icon: _smallIcon,
      color: Color(_kIconColor),
    );

    await _local.show(
      id: n.hashCode,
      title: n.title,
      body: n.body,
      notificationDetails: NotificationDetails(android: details),
      payload: message.data.isNotEmpty ? jsonEncode(message.data) : null,
    );
  }

  void _onColdTap(RemoteMessage message) {
    final String? link = message.data['url'] as String?;
    if (link != null && link.isNotEmpty) {
      _vault.stashPendingLink(link);
    }
  }

  void _onWarmTap(RemoteMessage message) {
    final String? link = message.data['url'] as String?;
    if (link != null && link.isNotEmpty) {
      onLink?.call(link);
    }
  }

  Future<Uint8List?> _fetchImage(String url) async {
    try {
      final dynamic res = await chipHttp
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) return res.bodyBytes as Uint8List;
    } catch (_) {}
    return null;
  }
}
