import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'push_service.dart';

/// Push notifications with Firebase Cloud Messaging (FCM).
///
/// - Each phone's FCM token is saved in the person's `users/{uid}` document
///   (`fcmTokens`), which only they can read.
/// - Cloud Functions (backend/functions/notifications.js) watch the
///   household's data and send notifications to those tokens through FCM.
class FirebasePushService implements PushService {

  /// The Android channel the notifications appear in. The Cloud Functions
  /// use the same id.
  static const _channel = AndroidNotificationChannel(
    'household',
    'Household updates',
    description: 'Messages, tasks, bills and shopping from your household',
    importance: Importance.high,
  );

  final _local = FlutterLocalNotificationsPlugin();
  StreamSubscription<String>? _tokenRefresh;
  StreamSubscription<RemoteMessage>? _foreground;
  bool _ready = false;

  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  DocumentReference<Map<String, dynamic>> _user(String uid) =>
      FirebaseFirestore.instance.collection('users').doc(uid);

  Future<void> _setUp() async {
    if (_ready) return;
    _ready = true;
    await _local.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    await _local
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);

    // While the app is open, the phone doesn't show FCM notifications by
    // itself. On iPhone it can be asked to; on Android we show it ourselves.
    await _messaging.setForegroundNotificationPresentationOptions(
        alert: true, badge: true, sound: true);
    _foreground = FirebaseMessaging.onMessage.listen((message) {
      final notification = message.notification;
      if (notification == null ||
          defaultTargetPlatform != TargetPlatform.android) {
        return;
      }
      _local.show(
        id: message.hashCode,
        title: notification.title,
        body: notification.body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _channel.id,
            _channel.name,
            channelDescription: _channel.description,
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
      );
    });
  }

  /// This phone's FCM token, or null if it can't get one (for example an
  /// iPhone without push set up).
  Future<String?> _token() async {
    try {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        // FCM on iPhone works through Apple's push service, which must hand
        // over its own token first.
        var apns = await _messaging.getAPNSToken();
        for (var i = 0; apns == null && i < 5; i++) {
          await Future<void>.delayed(const Duration(seconds: 1));
          apns = await _messaging.getAPNSToken();
        }
        if (apns == null) return null;
      }
      return await _messaging.getToken();
    } on Object catch (e) {
      debugPrint('No push token: $e');
      return null;
    }
  }

  @override
  Future<void> register(String uid) async {
    try {
      await _setUp();
      final permission = await _messaging.requestPermission();
      if (permission.authorizationStatus == AuthorizationStatus.denied) return;

      final token = await _token();
      if (token == null) return;
      await _user(uid).update({
        'fcmTokens': FieldValue.arrayUnion([token]),
      });
      await _tokenRefresh?.cancel();
      _tokenRefresh = _messaging.onTokenRefresh.listen((token) {
        _user(uid).update({
          'fcmTokens': FieldValue.arrayUnion([token]),
        }).ignore();
      });
    } on Object catch (e) {
      debugPrint('Could not set up push notifications: $e');
    }
  }

  @override
  Future<void> unregister(String uid) async {
    try {
      await _tokenRefresh?.cancel();
      _tokenRefresh = null;
      final token = await _token();
      if (token == null) return;
      await _user(uid).update({
        'fcmTokens': FieldValue.arrayRemove([token]),
      });
      await _messaging.deleteToken();
    } on Object catch (e) {
      debugPrint('Could not turn off push notifications: $e');
    }
  }

  void dispose() {
    _tokenRefresh?.cancel();
    _foreground?.cancel();
  }
}
