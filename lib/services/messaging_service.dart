import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

class MessagingService {
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;

  Future<void> initialize() async {
    try {
      // Request permission (required for iOS)
      NotificationSettings settings = await _firebaseMessaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        debugPrint('User granted permission for push notifications');
        
        // Get the token
        String? token = await _firebaseMessaging.getToken();
        debugPrint('Firebase Messaging Token: $token');

        // Listen to token updates
        _firebaseMessaging.onTokenRefresh.listen((newToken) {
          debugPrint('Firebase Messaging Token refreshed: $newToken');
          // TODO: Save the token to your database if needed
        });
      } else {
        debugPrint('User declined or has not accepted permission');
      }
    } catch (e) {
      debugPrint('Error initializing messaging: $e');
    }
  }
}
