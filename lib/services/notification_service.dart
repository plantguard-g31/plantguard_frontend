import 'dart:async';
import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../api_service.dart';

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const String channelId = 'plantguard_high_importance';

  static const String channelName = 'PlantGuard Notifications';

  static const String channelDescription =
      'Important crop diagnosis and treatment notifications.';

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    channelId,
    channelName,
    description: channelDescription,
    importance: Importance.high,
    playSound: true,
    enableVibration: true,
    showBadge: true,
  );

  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  Future<void>? _initializationFuture;

  bool get isInitialized => _initializationFuture != null;

  /// Initializes Firebase Messaging and local notifications.
  ///
  /// This does not request permission automatically.
  /// Permission is requested only when the user turns the switch ON.
  Future<void> initialize() {
    return _initializationFuture ??= _initialize();
  }

  Future<void> _initialize() async {
    await _initializeLocalNotifications();
    await _createAndroidNotificationChannel();
    await _configureFirebaseMessaging();
  }

  Future<void> _initializeLocalNotifications() async {
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings =
        InitializationSettings(android: androidSettings);

    await _localNotifications.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: _handleLocalNotificationTap,
    );
  }

  Future<void> _createAndroidNotificationChannel() async {
    final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
        _localNotifications
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();

    await androidImplementation?.createNotificationChannel(_channel);
  }

  /// Requests notification permission from Android.
  Future<NotificationSettings> requestPermission() async {
    final NotificationSettings settings = await _firebaseMessaging
        .requestPermission(
          alert: true,
          announcement: false,
          badge: true,
          carPlay: false,
          criticalAlert: false,
          provisional: false,
          sound: true,
        );

    debugPrint(
      'Notification permission: '
      '${settings.authorizationStatus.name}',
    );

    return settings;
  }

  /// Returns the current Android notification permission.
  Future<NotificationSettings> getNotificationSettings() {
    return _firebaseMessaging.getNotificationSettings();
  }

  /// Returns true when notification permission is granted.
  bool hasPermission(AuthorizationStatus status) {
    return status == AuthorizationStatus.authorized ||
        status == AuthorizationStatus.provisional;
  }

  /// Returns the current Firebase Cloud Messaging token.
  Future<String?> getFcmToken() {
    return _firebaseMessaging.getToken();
  }

  /// Turns notifications ON.
  ///
  /// This method:
  /// 1. Requests Android permission.
  /// 2. Sends the FCM token to the backend.
  /// 3. Enables backend notification preferences.
  Future<bool> enableNotifications() async {
    final NotificationSettings settings = await requestPermission();

    if (!hasPermission(settings.authorizationStatus)) {
      return false;
    }

    final bool tokenRegistered = await syncTokenWithBackend();

    if (!tokenRegistered) {
      throw Exception('The notification device could not be registered.');
    }

    await ApiService.updateNotificationPreferences(enabled: true);

    debugPrint('PlantGuard notifications enabled.');

    return true;
  }

  /// Turns notifications OFF.
  ///
  /// The Firebase token is kept, but the backend preferences
  /// are disabled so the backend should stop sending notifications.
  Future<void> disableNotifications() async {
    await ApiService.updateNotificationPreferences(enabled: false);

    await _localNotifications.cancelAll();

    debugPrint('PlantGuard notifications disabled.');
  }

  /// Sends the current Firebase token to the backend.
  Future<bool> syncTokenWithBackend() async {
    final NotificationSettings settings = await getNotificationSettings();

    if (!hasPermission(settings.authorizationStatus)) {
      debugPrint(
        'FCM token was not synchronized because '
        'notification permission is not enabled.',
      );

      return false;
    }

    final String? accessToken = await ApiService.getToken();

    if (accessToken == null || accessToken.trim().isEmpty) {
      debugPrint(
        'FCM token was not synchronized because '
        'the user is not authenticated.',
      );

      return false;
    }

    final String? fcmToken = await _firebaseMessaging.getToken();

    if (fcmToken == null || fcmToken.trim().isEmpty) {
      throw Exception('Firebase has not generated a notification token yet.');
    }

    await ApiService.updateFcmToken(fcmToken: fcmToken.trim());

    debugPrint('FCM token synchronized with the PlantGuard backend.');

    return true;
  }

  Future<void> _configureFirebaseMessaging() async {
    FirebaseMessaging.onMessage.listen(
      _handleForegroundMessage,
      onError: (Object error) {
        debugPrint(
          'Foreground notification stream error: '
          '$error',
        );
      },
    );

    FirebaseMessaging.onMessageOpenedApp.listen(
      _handleRemoteNotificationTap,
      onError: (Object error) {
        debugPrint(
          'Notification-open stream error: '
          '$error',
        );
      },
    );

    final RemoteMessage? initialMessage = await _firebaseMessaging
        .getInitialMessage();

    if (initialMessage != null) {
      _handleRemoteNotificationTap(initialMessage);
    }

    await _synchronizeInitialTokenWhenEnabled();

    _firebaseMessaging.onTokenRefresh.listen(
      (String refreshedToken) {
        if (kDebugMode) {
          debugPrint(
            'PLANTGUARD REFRESHED FCM TOKEN: '
            '$refreshedToken',
          );
        }

        unawaited(_syncSpecificTokenWhenEnabled(refreshedToken));
      },
      onError: (Object error) {
        debugPrint('FCM token refresh error: $error');
      },
    );
  }

  Future<void> _synchronizeInitialTokenWhenEnabled() async {
    try {
      final bool notificationsEnabled =
          await ApiService.getNotificationsEnabled();

      if (!notificationsEnabled) {
        debugPrint(
          'Initial FCM token was not synchronized '
          'because notifications are turned off.',
        );

        return;
      }

      final NotificationSettings settings = await getNotificationSettings();

      if (!hasPermission(settings.authorizationStatus)) {
        debugPrint(
          'Initial FCM token was not synchronized '
          'because permission is not granted.',
        );

        return;
      }

      await syncTokenWithBackend();
    } catch (error) {
      debugPrint(
        'Could not synchronize the initial FCM token: '
        '$error',
      );
    }
  }

  Future<void> _syncSpecificTokenWhenEnabled(String token) async {
    final String cleanedToken = token.trim();

    if (cleanedToken.isEmpty) {
      return;
    }

    final bool notificationsEnabled =
        await ApiService.getNotificationsEnabled();

    if (!notificationsEnabled) {
      debugPrint(
        'Refreshed FCM token was not synchronized '
        'because notifications are turned off.',
      );

      return;
    }

    final String? accessToken = await ApiService.getToken();

    if (accessToken == null || accessToken.trim().isEmpty) {
      return;
    }

    final NotificationSettings settings = await getNotificationSettings();

    if (!hasPermission(settings.authorizationStatus)) {
      debugPrint(
        'Refreshed FCM token was not synchronized '
        'because permission is not granted.',
      );
      return;
    }

    try {
      await ApiService.updateFcmToken(fcmToken: cleanedToken);

      debugPrint('Updated FCM token synchronized with backend.');
    } catch (error) {
      debugPrint(
        'Could not synchronize the FCM token: '
        '$error',
      );
    }
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    final bool notificationsEnabled =
        await ApiService.getNotificationsEnabled();

    if (!notificationsEnabled) {
      debugPrint(
        'Foreground notification ignored because '
        'notifications are turned off.',
      );

      return;
    }

    debugPrint(
      'Foreground notification received: '
      '${message.messageId}',
    );

    debugPrint(
      'Foreground notification data: '
      '${message.data}',
    );

    final RemoteNotification? remoteNotification = message.notification;

    final String title =
        _cleanNullableText(remoteNotification?.title) ??
        _readDataValue(message.data, <String>['title', 'notification_title']) ??
        'PlantGuard';

    final String? body =
        _cleanNullableText(remoteNotification?.body) ??
        _readDataValue(message.data, <String>[
          'body',
          'message',
          'notification_message',
        ]);

    if (body == null) {
      debugPrint(
        'Notification was not displayed because '
        'it did not contain a message body.',
      );

      return;
    }

    await showLocalNotification(title: title, body: body, data: message.data);
  }

  /// Displays a notification while the app is open.
  Future<void> showLocalNotification({
    required String title,
    required String body,
    Map<String, dynamic> data = const <String, dynamic>{},
  }) async {
    final bool notificationsEnabled =
        await ApiService.getNotificationsEnabled();

    if (!notificationsEnabled) {
      return;
    }

    final String cleanedTitle = title.trim();

    final String cleanedBody = body.trim();

    if (cleanedBody.isEmpty) {
      return;
    }

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          channelId,
          channelName,
          channelDescription: channelDescription,
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
          showWhen: true,
          category: AndroidNotificationCategory.reminder,
        );

    const NotificationDetails notificationDetails = NotificationDetails(
      android: androidDetails,
    );

    final int notificationId = DateTime.now().millisecondsSinceEpoch.remainder(
      2147483647,
    );

    await _localNotifications.show(
      id: notificationId,
      title: cleanedTitle.isEmpty ? 'PlantGuard' : cleanedTitle,
      body: cleanedBody,
      notificationDetails: notificationDetails,
      payload: data.isEmpty ? null : jsonEncode(data),
    );
  }

  void _handleRemoteNotificationTap(RemoteMessage message) {
    debugPrint(
      'Remote notification opened: '
      '${message.messageId}',
    );

    debugPrint(
      'Remote notification opened data: '
      '${message.data}',
    );
  }

  void _handleLocalNotificationTap(NotificationResponse response) {
    debugPrint(
      'Local notification opened with payload: '
      '${response.payload}',
    );

    final String? payload = response.payload;

    if (payload == null || payload.trim().isEmpty) {
      return;
    }

    try {
      final dynamic decodedPayload = jsonDecode(payload);

      if (decodedPayload is Map) {
        final Map<String, dynamic> data = Map<String, dynamic>.from(
          decodedPayload,
        );

        debugPrint(
          'Decoded local notification data: '
          '$data',
        );
      }
    } catch (error) {
      debugPrint(
        'Could not decode notification payload: '
        '$error',
      );
    }
  }

  String? _cleanNullableText(String? value) {
    final String cleanedValue = value?.trim() ?? '';

    if (cleanedValue.isEmpty) {
      return null;
    }

    return cleanedValue;
  }

  String? _readDataValue(Map<String, dynamic> data, List<String> keys) {
    for (final String key in keys) {
      final String value = data[key]?.toString().trim() ?? '';

      if (value.isNotEmpty) {
        return value;
      }
    }

    return null;
  }
}
