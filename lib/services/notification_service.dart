import 'dart:convert';
import 'dart:io';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationService {
  static final _firebaseMessaging = FirebaseMessaging.instance;
  static final _flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    // Request permissions
    if (Platform.isIOS) {
      await _firebaseMessaging.requestPermission(alert: true, badge: true, sound: true);
    }

    // Android channel
    const androidChannel = AndroidNotificationChannel(
      'high_importance_channel',
      'High Importance Notifications',
      importance: Importance.max,
    );

    await _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(androidChannel);

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _flutterLocalNotificationsPlugin.initialize(initSettings);

    // Token
    final token = await _firebaseMessaging.getToken();
    print("📱 FCM Token: $token");

    // Foreground handler
    FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
      await _saveNotification(message);
      _showLocalNotification(message);
    });

    // Background to foreground
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) async {
      await _saveNotification(message);
    });

    // Terminated state
    final initialMessage = await _firebaseMessaging.getInitialMessage();
    if (initialMessage != null) {
      await _saveNotification(initialMessage);
    }
  }

  static Future<void> _showLocalNotification(RemoteMessage message) async {
    const androidDetails = AndroidNotificationDetails(
      'high_importance_channel',
      'High Importance Notifications',
      importance: Importance.max,
      priority: Priority.high,
    );

    const notificationDetails = NotificationDetails(android: androidDetails);

    await _flutterLocalNotificationsPlugin.show(
      message.notification.hashCode,
      message.notification?.title,
      message.notification?.body,
      notificationDetails,
    );
  }

  /// ✅ Save notification locally with timestamp
  static Future<void> _saveNotification(RemoteMessage message) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> existing = prefs.getStringList('notifications') ?? [];

    final newNotification = {
      'title': message.notification?.title ?? 'No Title',
      'body': message.notification?.body ?? 'No Body',
      'timestamp': DateTime.now().toIso8601String(),
    };

    existing.insert(0, jsonEncode(newNotification)); // newest first
    await prefs.setStringList('notifications', existing);
  }

  /// ✅ Public method to load all saved notifications
  static Future<List<Map<String, dynamic>>> getSavedNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> saved = prefs.getStringList('notifications') ?? [];

    return saved.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();
  }

  /// ✅ Public method to clear all notifications
  static Future<void> clearNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('notifications');
  }
}
