// fcm.dart
import 'dart:io';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:onpick/network/app_config.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
FlutterLocalNotificationsPlugin();

const AndroidNotificationChannel _channel = AndroidNotificationChannel(
  'high_importance_channel',
  'High Importance Notifications',
  description: 'Used for important notifications.',
  importance: Importance.high,
  playSound: true,
);

Future<void> initFCM() async {
  final messaging = FirebaseMessaging.instance;

  // 🔐 Permission
  await messaging.requestPermission(
    alert: true,
    badge: true,
    sound: true,
  );

  // ── Local notifications init ─────────────────────────
  const AndroidInitializationSettings androidSettings =
  AndroidInitializationSettings('@mipmap/ic_launcher');

  const DarwinInitializationSettings iosSettings =
  DarwinInitializationSettings(
    requestAlertPermission: true,
    requestBadgePermission: true,
    requestSoundPermission: true,
  );

  await flutterLocalNotificationsPlugin.initialize(
    settings: const InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    ),
    onDidReceiveNotificationResponse: (NotificationResponse response) {
      // Notification tap handle பண்ண இங்க செய்யலாம்
      print("🔔 Notification tapped: ${response.payload}");
    },
  );

  // ── Android channel create ───────────────────────────
  if (Platform.isAndroid) {
    await flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation;
    AndroidFlutterLocalNotificationsPlugin>()!.createNotificationChannel(_channel);
  }

  // ── iOS foreground options ───────────────────────────
  await FirebaseMessaging.instance
      .setForegroundNotificationPresentationOptions(
    alert: false, // நாமே local notification show பண்றோம்
    badge: true,
    sound: true,
  );

  // 📲 FCM Token
  final token = await messaging.getToken();
  print("🔥 FCM TOKEN: $token");
  if (token != null) {
    await AppConfig.pref.setString("fcm_token", token);
  }

  // 🔄 Token refresh
  FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
    print("🔄 NEW FCM TOKEN: $newToken");
    await AppConfig.pref.setString("fcm_token", newToken);
  });

  // 📩 FOREGROUND — native notification show பண்ணு
  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    print("📩 FOREGROUND: ${message.notification?.title}");

    final notification = message.notification;
    if (notification == null) return;

    flutterLocalNotificationsPlugin.show(
      id: notification.hashCode,           // ✅ positional (id)
      title : notification.title,              // ✅ positional (title)
      body :notification.body,               // ✅ positional (body)
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          playSound: true,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );
  });

  // 🔥 Background/Terminated notification click
  FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
    print("📲 Notification Clicked: ${message.data}");
  });
}

extension on () {
  createNotificationChannel(AndroidNotificationChannel channel) {}
}

extension on Type {
  void operator >(other) {}
}