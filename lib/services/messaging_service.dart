import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MessagingService {
  MessagingService._();

  static final MessagingService instance = MessagingService._();

  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static const _orderChannelId = 'order_updates';
  static const _orderChannelName = 'Order updates';

  SupabaseClient get _db => Supabase.instance.client;

  Future<void> initialize() async {
    try {
      await _initLocalNotifications();

      final settings = await _firebaseMessaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus != AuthorizationStatus.authorized &&
          settings.authorizationStatus != AuthorizationStatus.provisional) {
        debugPrint('User declined push notification permissions');
        return;
      }

      if (!kIsWeb) {
        await _firebaseMessaging.setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );
      }

      final token = await _firebaseMessaging.getToken();
      await _saveTokenToSupabase(token);

      _firebaseMessaging.onTokenRefresh.listen((newToken) async {
        await _saveTokenToSupabase(newToken);
      });

      FirebaseMessaging.onMessage.listen(_showForegroundNotification);

      FirebaseMessaging.onMessageOpenedApp.listen((message) {
        debugPrint('Push tapped: ${message.data}');
      });
    } catch (e) {
      debugPrint('Error initializing messaging: $e');
    }
  }

  Future<void> _initLocalNotifications() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings();
    await _localNotifications.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
    );

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          _orderChannelId,
          _orderChannelName,
          description: 'Live updates when your order status changes',
          importance: Importance.high,
          playSound: true,
        ),
      );
    }
  }

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;

    final orderId = message.data['order_id']?.toString() ?? '';
    final newStatus = message.data['new_status']?.toString() ?? '';
    final tag = orderId.isNotEmpty && newStatus.isNotEmpty
        ? 'order_${orderId}_$newStatus'
        : message.messageId;

    final androidDetails = AndroidNotificationDetails(
      _orderChannelId,
      _orderChannelName,
      channelDescription: 'Live updates when your order status changes',
      importance: Importance.high,
      priority: Priority.high,
      tag: tag,
    );
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    await _localNotifications.show(
      tag?.hashCode ?? notification.hashCode,
      notification.title,
      notification.body,
      NotificationDetails(android: androidDetails, iOS: iosDetails),
    );

    debugPrint(
      'Foreground push shown: ${notification.title} | ${notification.body}',
    );
  }

  Future<void> _saveTokenToSupabase(String? token) async {
    if (token == null || token.trim().isEmpty) return;

    final userId = _db.auth.currentUser?.id;
    if (userId == null) {
      debugPrint('Skipping token save: user not logged in');
      return;
    }

    try {
      await _db.from('users').update({'fcm_token': token.trim()}).eq('id', userId);
      debugPrint('Push token synced to Supabase for user $userId');
    } catch (e) {
      debugPrint('Failed to save push token in Supabase: $e');
    }
  }
}
