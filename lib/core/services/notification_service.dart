import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import 'firebase_service.dart';

class NotificationService {
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  Future<void> initialize() async {
    // Initialize local notifications
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // Request permissions
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    // Initialize Firebase Messaging
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_handleBackgroundMessage);
    
    // Handle terminated app notification
    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      _handleTerminatedMessage(initialMessage);
    }
  }

  Future<void> showLocalNotification({
    required String title,
    required String body,
    String? channelId,
    Map<String, dynamic>? data,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      AppConstants.notificationChannelSummary,
      'Summary Notifications',
      channelDescription: 'Notifications for document summaries',
      importance: Importance.high,
      priority: Priority.high,
    );

    const iosDetails = DarwinNotificationDetails();

    const notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title,
      body,
      notificationDetails,
      payload: data?.toString(),
    );
  }

  Future<void> showSummaryReadyNotification(String documentId) async {
    await showLocalNotification(
      title: 'Document Summary Ready',
      body: 'Your document has been processed and summarized.',
      channelId: AppConstants.notificationChannelSummary,
      data: {'type': 'summary', 'documentId': documentId},
    );
  }

  Future<void> showExpenseSavedNotification(String amount, String category) async {
    await showLocalNotification(
      title: 'Expense Saved',
      body: '₹$amount in $category',
      channelId: AppConstants.notificationChannelExpense,
      data: {'type': 'expense_saved'},
    );
  }

  Future<void> showExpenseReportNotification() async {
    await showLocalNotification(
      title: 'Expense Report Ready',
      body: 'Your monthly expense report is ready to view.',
      channelId: AppConstants.notificationChannelExpense,
      data: {'type': 'expense_report'},
    );
  }

  Future<void> showPaymentSuccessNotification() async {
    await showLocalNotification(
      title: 'Payment Successful',
      body: 'Thank you for your purchase! Premium features are now active.',
      channelId: AppConstants.notificationChannelPayment,
      data: {'type': 'payment_success'},
    );
  }

  void _handleForegroundMessage(RemoteMessage message) {
    // Show notification when app is in foreground
    showLocalNotification(
      title: message.notification?.title ?? 'Notification',
      body: message.notification?.body ?? message.data['body'] ?? '',
      data: message.data,
    );
  }

  void _handleBackgroundMessage(RemoteMessage message) {
    // Handle notification tap when app is in background
    debugPrint('Background message received: ${message.data}');
    _navigateToScreen(message.data);
  }

  void _handleTerminatedMessage(RemoteMessage message) {
    // Handle notification tap when app was terminated
    debugPrint('Terminated message received: ${message.data}');
    _navigateToScreen(message.data);
  }

  void _onNotificationTapped(NotificationResponse response) {
    // Handle local notification tap
    debugPrint('Notification tapped: ${response.payload}');
    if (response.payload != null) {
      try {
        // Parse payload if it's JSON string
        // For now, just log it
      } catch (e) {
        debugPrint('Error parsing notification payload: $e');
      }
    }
  }

  void _navigateToScreen(Map<String, dynamic> data) {
    final type = data['type'] as String?;
    debugPrint('Navigating to screen: $type');
    // Navigation will be handled by app router
    // This is called from background handlers
  }

  // Get FCM token
  Future<String?> getFCMToken() async {
    try {
      return await FirebaseService.messaging.getToken();
    } catch (e) {
      debugPrint('Failed to get FCM token: $e');
      return null;
    }
  }
}

