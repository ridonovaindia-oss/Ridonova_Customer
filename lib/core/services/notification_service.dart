import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../firebase_options.dart';
import '../constants/api_endpoints.dart';
import '../network/auth_interceptor.dart';

/// Top-level background message handler for FCM
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  debugPrint('FCM Background Message Received: ${message.messageId}');
}

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

class NotificationService {
  FirebaseMessaging? _messagingInstance;

  FirebaseMessaging get _firebaseMessaging {
    _messagingInstance ??= FirebaseMessaging.instance;
    return _messagingInstance!;
  }

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel _androidChannel =
      AndroidNotificationChannel(
    'ridonova_channel',
    'Ride Updates',
    description: 'Notifications for ride status and captain arrival',
    importance: Importance.max,
    playSound: true,
  );

  Future<void> initialize() async {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } catch (e) {
      debugPrint('Firebase.initializeApp note: $e');
    }

    try {
      // Request permission for push notifications
      NotificationSettings settings =
          await _firebaseMessaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      debugPrint(
          'FCM Authorization status: ${settings.authorizationStatus}');

      // Enable Foreground Presentation options for iOS
      await _firebaseMessaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      // Local Notification initialization setup
      const androidInit =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosInit = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      const initSettings =
          InitializationSettings(android: androidInit, iOS: iosInit);

      await _localNotifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          debugPrint('Local notification clicked payload: ${response.payload}');
        },
      );

      // Create Android Notification Channel
      final androidPlugin =
          _localNotifications.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        await androidPlugin.createNotificationChannel(_androidChannel);
      }

      // Listen for foreground messages
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint('FCM Foreground message received: ${message.notification?.title}');
        _showNotification(message);
      });

      // Handle notification when app opened from background/terminated state
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        debugPrint('FCM Notification opened app: ${message.data}');
      });

      RemoteMessage? initialMessage =
          await _firebaseMessaging.getInitialMessage();
      if (initialMessage != null) {
        debugPrint('FCM App launched from terminated state via notification: ${initialMessage.data}');
      }

      // Listen for token refresh events
      _firebaseMessaging.onTokenRefresh.listen((newToken) {
        debugPrint('🔄 [FCM] Token refreshed: $newToken');
        _sendTokenToBackend(newToken);
      });

      // Fetch FCM Token on initialization and send to backend
      await getToken();
    } catch (e) {
      debugPrint('Notification Service initialization error: $e');
    }
  }

  /// Retrieves the current device's FCM token and sends to backend API
  Future<String?> getToken() async {
    try {
      final token = await _firebaseMessaging.getToken();
      debugPrint('FCM Registration Token: $token');
      if (token != null && token.isNotEmpty) {
        await _sendTokenToBackend(token);
      }
      return token;
    } catch (e) {
      debugPrint('Failed to fetch FCM token: $e');
      return null;
    }
  }

  /// Send FCM token to backend API (/api/fcm-token)
  Future<void> _sendTokenToBackend(String token) async {
    try {
      final dio = Dio(
        BaseOptions(
          baseUrl: ApiEndpoints.baseUrl,
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 15),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        ),
      );
      dio.interceptors.add(AuthInterceptor());

      final response = await dio.post(
        ApiEndpoints.updateFcmToken,
        data: {'fcmToken': token},
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        debugPrint('✅ [FCM] Token successfully saved/updated in backend API.');
      } else {
        debugPrint('⚠️ [FCM] Failed to sync token with backend: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('⚠️ [FCM] Error syncing token with backend (User might not be logged in yet): $e');
    }
  }

  /// Stream of FCM token refresh events
  Stream<String>? get onTokenRefresh {
    try {
      return _firebaseMessaging.onTokenRefresh;
    } catch (e) {
      debugPrint('Failed to get FCM onTokenRefresh stream: $e');
      return null;
    }
  }

  /// Subscribe to specific FCM Topic
  Future<void> subscribeToTopic(String topic) async {
    try {
      await _firebaseMessaging.subscribeToTopic(topic);
      debugPrint('Subscribed to FCM topic: $topic');
    } catch (e) {
      debugPrint('Failed to subscribe to topic $topic: $e');
    }
  }

  /// Unsubscribe from specific FCM Topic
  Future<void> unsubscribeFromTopic(String topic) async {
    try {
      await _firebaseMessaging.unsubscribeFromTopic(topic);
      debugPrint('Unsubscribed from FCM topic: $topic');
    } catch (e) {
      debugPrint('Failed to unsubscribe from topic $topic: $e');
    }
  }

  Future<void> _showNotification(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;

    final androidDetails = AndroidNotificationDetails(
      _androidChannel.id,
      _androidChannel.name,
      channelDescription: _androidChannel.description,
      importance: Importance.max,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    final notificationDetails =
        NotificationDetails(android: androidDetails, iOS: iosDetails);

    await _localNotifications.show(
      message.hashCode,
      notification.title ?? 'Ride Update',
      notification.body ?? '',
      notificationDetails,
      payload: message.data.toString(),
    );
  }
}
