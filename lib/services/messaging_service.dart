import 'package:firebase_messaging/firebase_messaging.dart';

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
        print('User granted permission for push notifications');
        
        // Get the token
        String? token = await _firebaseMessaging.getToken();
        print('Firebase Messaging Token: $token');

        // Listen to token updates
        _firebaseMessaging.onTokenRefresh.listen((newToken) {
          print('Firebase Messaging Token refreshed: $newToken');
          // TODO: Save the token to your database if needed
        });
      } else {
        print('User declined or has not accepted permission');
      }
    } catch (e) {
      print('Error initializing messaging: $e');
    }
  }
}
