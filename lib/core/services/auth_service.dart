import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import '../constants/app_constants.dart';
import 'firebase_service.dart';
import '../utils/hive_helper.dart';

class AuthService {
  // Google Sign-In instance with better configuration
  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
    // Use the web client ID from google-services.json for better compatibility
    // This is the OAuth client with client_type 3 (web client)
    serverClientId:
        '1004803326142-c3ucj6bsq7jl8urr1s49cfk2mskl29fn.apps.googleusercontent.com',
  );
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  // Email/Password Sign Up
  static Future<UserCredential?> signUpWithEmailPassword({
    required String email,
    required String password,
    required String name,
  }) async {
    try {
      // Check if Firebase is initialized
      if (!FirebaseService.isInitialized) {
        throw Exception(
          'Firebase not initialized. Error: ${FirebaseService.initializationError ?? "Unknown error"}',
        );
      }

      print('📝 Attempting to create user with email: $email');
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      print('✅ User created successfully: ${credential.user?.uid}');

      if (credential.user == null) {
        throw Exception('Failed to create user account');
      }

      // Update display name
      try {
        await credential.user!.updateDisplayName(name);
        await credential.user!.reload();
      } catch (e) {
        // Continue even if display name update fails
      }

      // Save user to Firestore
      try {
        await FirebaseService.firestore
            .collection(AppConstants.usersCollection)
            .doc(credential.user!.uid)
            .set({
              'uid': credential.user!.uid,
              'email': email,
              'name': name,
              'createdAt': DateTime.now().toIso8601String(),
              'updatedAt': DateTime.now().toIso8601String(),
              'provider': 'email',
            }, SetOptions(merge: true));
      } catch (e) {
        // Continue even if Firestore save fails
        print('Warning: Failed to save user to Firestore: $e');
      }

      // Merge guest data if exists
      try {
        await _mergeGuestData(credential.user!.uid);
      } catch (e) {
        // Continue even if merge fails
      }

      return credential;
    } catch (e) {
      print('❌ Sign up error: $e');
      final errorCode = e.toString().toLowerCase();
      if (errorCode.contains('email-already-in-use')) {
        throw Exception('email-already-in-use');
      } else if (errorCode.contains('weak-password')) {
        throw Exception('weak-password');
      } else if (errorCode.contains('invalid-email')) {
        throw Exception('invalid-email');
      } else if (errorCode.contains('network') ||
          errorCode.contains('socket')) {
        throw Exception('network-error: Please check your internet connection');
      } else if (errorCode.contains('firebase not initialized')) {
        throw Exception('Firebase not initialized. Please restart the app.');
      } else {
        throw Exception('Sign up failed: ${e.toString()}');
      }
    }
  }

  // Email/Password Sign In
  static Future<UserCredential?> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    try {
      // Check if Firebase is initialized
      if (!FirebaseService.isInitialized) {
        throw Exception(
          'Firebase not initialized. Error: ${FirebaseService.initializationError ?? "Unknown error"}',
        );
      }

      print('🔐 Attempting to sign in with email: $email');

      // Ensure we sign out any existing user first
      try {
        if (_auth.currentUser != null) {
          await _auth.signOut();
          print('🔄 Signed out previous user');
        }
      } catch (e) {
        print('⚠️ Warning: Could not sign out previous user: $e');
      }

      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      print('✅ Sign in successful: ${credential.user?.uid}');

      if (credential.user == null) {
        throw Exception('Failed to sign in: No user returned');
      }

      // Reload user to get latest data
      await credential.user!.reload();
      final updatedUser = _auth.currentUser;
      print('✅ User reloaded: ${updatedUser?.email}');

      // Merge guest data if exists
      try {
        await _mergeGuestData(credential.user!.uid);
      } catch (e) {
        // Continue even if merge fails
      }

      return credential;
    } catch (e) {
      print('❌ Sign in error: $e');
      print('❌ Error type: ${e.runtimeType}');

      // Handle FirebaseAuthException specifically
      if (e is FirebaseAuthException) {
        print('❌ FirebaseAuthException code: ${e.code}');
        print('❌ FirebaseAuthException message: ${e.message}');

        switch (e.code) {
          case 'user-not-found':
            throw Exception('user-not-found');
          case 'wrong-password':
            throw Exception('wrong-password');
          case 'invalid-email':
            throw Exception('invalid-email');
          case 'user-disabled':
            throw Exception('user-disabled');
          case 'too-many-requests':
            throw Exception('too-many-requests');
          case 'operation-not-allowed':
            throw Exception(
              'Email/Password authentication is not enabled in Firebase Console',
            );
          case 'network-request-failed':
            throw Exception(
              'network-error: Please check your internet connection',
            );
          default:
            throw Exception('Sign in failed: ${e.message ?? e.code}');
        }
      }

      // Handle generic exceptions
      final errorCode = e.toString().toLowerCase();
      if (errorCode.contains('user-not-found')) {
        throw Exception('user-not-found');
      } else if (errorCode.contains('wrong-password')) {
        throw Exception('wrong-password');
      } else if (errorCode.contains('invalid-email')) {
        throw Exception('invalid-email');
      } else if (errorCode.contains('network') ||
          errorCode.contains('socket')) {
        throw Exception('network-error: Please check your internet connection');
      } else if (errorCode.contains('firebase not initialized')) {
        throw Exception('Firebase not initialized. Please restart the app.');
      } else if (errorCode.contains('operation-not-allowed')) {
        throw Exception(
          'Email/Password authentication is not enabled in Firebase Console',
        );
      } else {
        throw Exception('Sign in failed: ${e.toString()}');
      }
    }
  }

  // Google Sign In
  static Future<UserCredential?> signInWithGoogle() async {
    try {
      // Check if Firebase is initialized
      if (!FirebaseService.isInitialized) {
        throw Exception(
          'Firebase not initialized. Error: ${FirebaseService.initializationError ?? "Unknown error"}',
        );
      }

      print('🔐 Attempting Google Sign In...');
      print('📱 Checking Google Sign-In availability...');

      // Check if Google Play Services is available
      try {
        final isSignedIn = await _googleSignIn.isSignedIn();
        print(
          '🔍 Google Sign-In status: ${isSignedIn ? "Previously signed in" : "Not signed in"}',
        );
      } catch (e) {
        print('⚠️ Could not check Google Sign-In status: $e');
      }

      // Sign out from any previous session to ensure fresh login
      try {
        await _googleSignIn.signOut();
        print('✅ Signed out from previous session');
      } catch (e) {
        print('⚠️ Sign out warning (can ignore): $e');
      }

      print('🔐 Requesting Google Sign-In...');
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      print(
        '📧 Google user result: ${googleUser?.email ?? "null (user cancelled)"}',
      );

      if (googleUser == null) {
        print('ℹ️ User cancelled Google Sign-In');
        return null; // User cancelled
      }

      print('✅ Google user selected: ${googleUser.email}');

      print('🔑 Requesting authentication tokens...');
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      print(
        '🔑 Access token: ${googleAuth.accessToken != null ? "✅ Received" : "❌ Missing"}',
      );
      print(
        '🔑 ID token: ${googleAuth.idToken != null ? "✅ Received" : "❌ Missing"}',
      );

      if (googleAuth.accessToken == null || googleAuth.idToken == null) {
        print(
          '❌ Missing tokens: accessToken=${googleAuth.accessToken != null}, idToken=${googleAuth.idToken != null}',
        );
        throw Exception(
          'DEVELOPER_ERROR: Failed to get Google authentication tokens.\n\n'
          'SHA-1 fingerprint must be added to Firebase Console.\n\n'
          'Your SHA-1: 53:1F:DA:5B:9B:FA:44:90:C6:83:08:60:8F:06:00:BF:4D:57:B2:CA\n\n'
          'Add it at: Firebase Console → Project Settings → Your apps → Android → SHA fingerprints',
        );
      }

      print('🔐 Creating Firebase credential...');
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      print('🔥 Signing in to Firebase with Google credential...');
      final userCredential = await _auth
          .signInWithCredential(credential)
          .timeout(
            const Duration(seconds: 30),
            onTimeout: () {
              throw Exception(
                'Sign-in timeout. Please check your internet connection and try again.',
              );
            },
          );
      print('✅ Firebase sign-in successful');

      if (userCredential.user == null) {
        throw Exception('Failed to sign in: No user returned');
      }

      // Save user to Firestore
      try {
        await FirebaseService.firestore
            .collection(AppConstants.usersCollection)
            .doc(userCredential.user!.uid)
            .set({
              'uid': userCredential.user!.uid,
              'email': userCredential.user!.email ?? '',
              'name': userCredential.user!.displayName ?? 'User',
              'photoUrl': userCredential.user!.photoURL ?? '',
              'createdAt': DateTime.now().toIso8601String(),
              'updatedAt': DateTime.now().toIso8601String(),
              'provider': 'google',
            }, SetOptions(merge: true));
      } catch (e) {
        // Continue even if Firestore save fails
        print('Warning: Failed to save user to Firestore: $e');
      }

      // Merge guest data
      try {
        await _mergeGuestData(userCredential.user!.uid);
      } catch (e) {
        // Continue even if merge fails
        print('Warning: Failed to merge guest data: $e');
      }

      print('✅ Google Sign In successful: ${userCredential.user?.uid}');
      return userCredential;
    } catch (e) {
      print('❌ Google Sign In error: $e');
      final errorMsg = e.toString().toLowerCase();
      if (errorMsg.contains('network_error') ||
          errorMsg.contains('network') ||
          errorMsg.contains('socket')) {
        throw Exception('Network error. Please check your internet connection');
      } else if (errorMsg.contains('sign_in_canceled') ||
          errorMsg.contains('canceled') ||
          errorMsg.contains('12500')) {
        return null; // User cancelled
      } else if (errorMsg.contains('sign_in_failed') ||
          errorMsg.contains('10') ||
          errorMsg.contains('developer_error') ||
          errorMsg.contains('apiException: 10')) {
        throw Exception(
          'DEVELOPER_ERROR (Code 10): SHA-1 fingerprint missing in Firebase.\n\n'
          '⚠️ REQUIRED: Add SHA-1 to Firebase Console!\n\n'
          'Steps:\n'
          '1. Visit: https://console.firebase.google.com/project/micro-investment-simulat-d19e2/settings/general\n'
          '2. Your apps → Android (com.example.expense_tracker_scanner)\n'
          '3. Click "Add fingerprint"\n'
          '4. Add: 53:1F:DA:5B:9B:FA:44:90:C6:83:08:60:8F:06:00:BF:4D:57:B2:CA\n'
          '5. Save → Download NEW google-services.json\n'
          '6. Replace android/app/google-services.json\n'
          '7. Wait 5 minutes → Rebuild app',
        );
      } else if (errorMsg.contains('firebase not initialized')) {
        throw Exception('Firebase not initialized. Please restart the app.');
      } else if (errorMsg.contains('platform_exception') ||
          errorMsg.contains('api')) {
        throw Exception(
          'Google Sign-In configuration error. Please check Firebase setup.',
        );
      } else {
        throw Exception(
          'Google sign in failed: ${errorMsg.replaceAll('exception: ', '')}',
        );
      }
    }
  }

  // Sign Out
  static Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }

  // Delete Account
  static Future<void> deleteAccount() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        throw Exception('No user is currently signed in');
      }

      final userId = user.uid;
      debugPrint('🗑️ Starting account deletion for user: $userId');

      // Delete all user data from Firestore
      await _deleteUserDataFromFirestore(userId);

      // Delete user data from local storage (Hive)
      await _deleteUserDataFromLocal(userId);

      // Delete Firebase Auth user
      await user.delete();
      debugPrint('✅ Account deleted successfully');

      // Sign out from Google
      await _googleSignIn.signOut();
    } catch (e) {
      debugPrint('❌ Error deleting account: $e');
      final errorMsg = e.toString();
      if (errorMsg.contains('requires-recent-login')) {
        throw Exception(
          'For security, please sign out and sign in again before deleting your account.',
        );
      } else {
        throw Exception('Failed to delete account: ${errorMsg.replaceAll('Exception: ', '')}');
      }
    }
  }

  // Delete all user data from Firestore
  static Future<void> _deleteUserDataFromFirestore(String userId) async {
    try {
      final firestore = FirebaseService.firestore;
      final batch = firestore.batch();

      // Delete user profile
      final userRef = firestore.collection(AppConstants.usersCollection).doc(userId);
      batch.delete(userRef);

      // Delete all documents
      final documentsSnapshot = await firestore
          .collection(AppConstants.documentsCollection)
          .where('userId', isEqualTo: userId)
          .get();
      for (var doc in documentsSnapshot.docs) {
        batch.delete(doc.reference);
      }

      // Delete all expenses
      final expensesSnapshot = await firestore
          .collection(AppConstants.expensesCollection)
          .where('userId', isEqualTo: userId)
          .get();
      for (var doc in expensesSnapshot.docs) {
        batch.delete(doc.reference);
      }

      // Delete all activities
      final activitiesSnapshot = await firestore
          .collection(AppConstants.activitiesCollection)
          .where('userId', isEqualTo: userId)
          .get();
      for (var doc in activitiesSnapshot.docs) {
        batch.delete(doc.reference);
      }

      // Delete all trips
      final tripsSnapshot = await firestore
          .collection(AppConstants.tripsCollection)
          .where('userId', isEqualTo: userId)
          .get();
      for (var doc in tripsSnapshot.docs) {
        batch.delete(doc.reference);
      }

      // Delete backups subcollection
      final backupsSnapshot = await userRef.collection('backups').get();
      for (var doc in backupsSnapshot.docs) {
        batch.delete(doc.reference);
      }

      // Commit all deletions
      await batch.commit();
      debugPrint('✅ All Firestore data deleted for user: $userId');
    } catch (e) {
      debugPrint('⚠️ Error deleting Firestore data: $e');
      // Continue even if Firestore deletion fails
    }
  }

  // Delete user data from local storage
  static Future<void> _deleteUserDataFromLocal(String userId) async {
    try {
      if (Hive.isBoxOpen(HiveHelper.userBoxName)) {
        final userBox = HiveHelper.userBox;
        // Clear all user data
        await userBox.clear();
        debugPrint('✅ Local user data deleted');
      }
    } catch (e) {
      debugPrint('⚠️ Error deleting local data: $e');
      // Continue even if local deletion fails
    }
  }

  // Forgot Password
  static Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } catch (e) {
      final errorMsg = e.toString();
      if (errorMsg.contains('user-not-found')) {
        throw Exception('No account found with this email address');
      } else if (errorMsg.contains('invalid-email')) {
        throw Exception('Invalid email address');
      } else if (errorMsg.contains('network')) {
        throw Exception('Network error. Please check your connection');
      } else {
        throw Exception(
          'Failed to send reset email: ${errorMsg.replaceAll('Exception: ', '')}',
        );
      }
    }
  }

  // Remember Me
  static Future<void> saveRememberMe(String email, String password) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('remember_email', email);
    await prefs.setString('remember_password', password);
  }

  static Future<Map<String, String?>> getRememberedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'email': prefs.getString('remember_email'),
      'password': prefs.getString('remember_password'),
    };
  }

  // Merge guest data into user account
  static Future<void> _mergeGuestData(String userId) async {
    try {
      // Get guest documents
      final guestDocs = HiveHelper.getGuestDocuments();
      for (var doc in guestDocs) {
        doc['userId'] = userId;
        await FirebaseService.firestore
            .collection(AppConstants.documentsCollection)
            .add(doc);
      }

      // Get guest expenses
      final guestExpenses = HiveHelper.getGuestExpenses();
      for (var expense in guestExpenses) {
        expense['userId'] = userId;
        await FirebaseService.firestore
            .collection(AppConstants.expensesCollection)
            .add(expense);
      }

      // Clear guest data after merge
      await HiveHelper.clearGuestData();
    } catch (e) {
      // Ignore merge errors
    }
  }
}
