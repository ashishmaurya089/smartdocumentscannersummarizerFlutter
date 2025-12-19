import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';

class FirebaseService {
  static FirebaseAuth get auth => FirebaseAuth.instance;
  static FirebaseFirestore get firestore => FirebaseFirestore.instance;
  static FirebaseStorage get storage => FirebaseStorage.instance;
  static FirebaseMessaging get messaging => FirebaseMessaging.instance;
  static FirebaseRemoteConfig get remoteConfig => FirebaseRemoteConfig.instance;
  static FirebaseCrashlytics get crashlytics => FirebaseCrashlytics.instance;

  static bool _initialized = false;
  static String? _initializationError;

  static Future<void> initialize() async {
    try {
      await Firebase.initializeApp();
      _initialized = true;
      _initializationError = null;
      debugPrint('✅ Firebase initialized successfully');

      // Initialize Crashlytics
      FlutterError.onError = (errorDetails) {
        try {
          crashlytics.recordFlutterFatalError(errorDetails);
        } catch (e) {
          // Ignore if Crashlytics fails
        }
      };
    } catch (e) {
      _initialized = false;
      _initializationError = e.toString();
      debugPrint('❌ Firebase initialization error: $e');
      debugPrint('Stack trace: ${StackTrace.current}');
      // Continue without Firebase if initialization fails
    }

    try {
      // Initialize Remote Config
      await remoteConfig.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          minimumFetchInterval: const Duration(hours: 1),
        ),
      );
      await remoteConfig.fetchAndActivate();
    } catch (e) {
      debugPrint('Remote Config error: $e');
      // Continue without Remote Config
    }

    try {
      // Initialize Messaging
      await messaging.requestPermission(alert: true, badge: true, sound: true);
    } catch (e) {
      debugPrint('Messaging permission error: $e');
      // Continue without messaging permissions
    }
  }

  static bool get isInitialized => _initialized;
  static String? get initializationError => _initializationError;

  static User? get currentUser => auth.currentUser;
  static bool get isAuthenticated => currentUser != null;

  // Check Firebase connection
  static Future<bool> checkConnection() async {
    try {
      if (!isInitialized) return false;
      await firestore.collection('_test').limit(1).get();
      return true;
    } catch (e) {
      debugPrint('Firebase connection check failed: $e');
      return false;
    }
  }
}
