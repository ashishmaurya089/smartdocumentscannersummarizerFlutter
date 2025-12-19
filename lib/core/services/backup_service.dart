import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/firebase_service.dart';
import '../constants/app_constants.dart';
import '../utils/hive_helper.dart';
import '../../data/repositories/document_repository.dart';
import '../../data/repositories/expense_repository.dart';
import 'activity_service.dart';

class BackupService {
  // Perform automatic backup
  static Future<bool> performAutoBackup() async {
    try {
      if (!FirebaseService.isAuthenticated) {
        debugPrint('User not authenticated, skipping backup');
        return false;
      }

      final userId = FirebaseService.currentUser!.uid;
      debugPrint('Starting auto backup for user: $userId');

      // Backup documents
      await _backupDocuments(userId);

      // Backup expenses
      await _backupExpenses(userId);

      // Backup activities
      await _backupActivities(userId);

      // Update last backup timestamp
      await _updateLastBackupTime(userId);

      debugPrint('Auto backup completed successfully');
      return true;
    } catch (e) {
      debugPrint('Auto backup error: $e');
      return false;
    }
  }

  // Backup documents
  static Future<void> _backupDocuments(String userId) async {
    try {
      final documents = await DocumentRepository.getAllDocuments();
      
      for (var doc in documents) {
        if (doc.id != null) {
          try {
            // Check if document exists in Firestore
            final docRef = FirebaseService.firestore
                .collection(AppConstants.documentsCollection)
                .doc(doc.id!);
            
            final docSnap = await docRef.get();
            
            if (!docSnap.exists) {
              // Document doesn't exist in cloud, save it
              await docRef.set({
                ...doc.toJson(),
                'userId': userId,
                'createdAt': FieldValue.serverTimestamp(),
                'updatedAt': FieldValue.serverTimestamp(),
              });
              debugPrint('Backed up document: ${doc.id}');
            } else {
              // Update existing document
              await docRef.update({
                ...doc.toJson(),
                'userId': userId,
                'updatedAt': FieldValue.serverTimestamp(),
              });
            }
          } catch (e) {
            debugPrint('Error backing up document ${doc.id}: $e');
            continue;
          }
        }
      }
    } catch (e) {
      debugPrint('Error backing up documents: $e');
    }
  }

  // Backup expenses
  static Future<void> _backupExpenses(String userId) async {
    try {
      final expenses = await ExpenseRepository.getAllExpenses();
      
      for (var expense in expenses) {
        if (expense.id != null) {
          try {
            // Check if expense exists in Firestore
            final expenseRef = FirebaseService.firestore
                .collection(AppConstants.expensesCollection)
                .doc(expense.id!);
            
            final expenseSnap = await expenseRef.get();
            
            if (!expenseSnap.exists) {
              // Expense doesn't exist in cloud, save it
              await expenseRef.set({
                ...expense.toJson(),
                'userId': userId,
                'createdAt': FieldValue.serverTimestamp(),
                'updatedAt': FieldValue.serverTimestamp(),
              });
              debugPrint('Backed up expense: ${expense.id}');
            } else {
              // Update existing expense
              await expenseRef.update({
                ...expense.toJson(),
                'userId': userId,
                'updatedAt': FieldValue.serverTimestamp(),
              });
            }
          } catch (e) {
            debugPrint('Error backing up expense ${expense.id}: $e');
            continue;
          }
        }
      }
    } catch (e) {
      debugPrint('Error backing up expenses: $e');
    }
  }

  // Backup activities
  static Future<void> _backupActivities(String userId) async {
    try {
      final activities = await ActivityService.getAllActivities();
      
      for (var activity in activities) {
        if (activity.id != null) {
          try {
            // Check if activity exists in Firestore
            final activityRef = FirebaseService.firestore
                .collection(AppConstants.activitiesCollection)
                .doc(activity.id!);
            
            final activitySnap = await activityRef.get();
            
            if (!activitySnap.exists) {
              // Activity doesn't exist in cloud, save it
              await activityRef.set({
                ...activity.toJson(),
                'userId': userId,
                'createdAt': FieldValue.serverTimestamp(),
              });
              debugPrint('Backed up activity: ${activity.id}');
            }
          } catch (e) {
            debugPrint('Error backing up activity ${activity.id}: $e');
            continue;
          }
        }
      }
    } catch (e) {
      debugPrint('Error backing up activities: $e');
    }
  }

  // Update last backup timestamp
  static Future<void> _updateLastBackupTime(String userId) async {
    try {
      final prefs = HiveHelper.box;
      final now = DateTime.now().toIso8601String();
      await prefs.put('last_backup_time', now);

      // Also save to Firestore
      await FirebaseService.firestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .update({
        'lastBackupTime': now,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error updating last backup time: $e');
    }
  }

  // Get last backup time
  static Future<DateTime?> getLastBackupTime() async {
    try {
      final prefs = HiveHelper.box;
      final lastBackupStr = prefs.get('last_backup_time');
      if (lastBackupStr != null) {
        return DateTime.parse(lastBackupStr.toString());
      }
      return null;
    } catch (e) {
      debugPrint('Error getting last backup time: $e');
      return null;
    }
  }

  // Check if backup is needed (if last backup was more than 24 hours ago)
  static Future<bool> isBackupNeeded() async {
    try {
      final lastBackup = await getLastBackupTime();
      if (lastBackup == null) {
        return true; // Never backed up
      }
      
      final now = DateTime.now();
      final difference = now.difference(lastBackup);
      return difference.inHours >= 24; // Backup if 24+ hours have passed
    } catch (e) {
      debugPrint('Error checking if backup needed: $e');
      return false;
    }
  }

  // Manual backup trigger
  static Future<Map<String, dynamic>> performManualBackup() async {
    try {
      final startTime = DateTime.now();
      final success = await performAutoBackup();
      final endTime = DateTime.now();
      final duration = endTime.difference(startTime);

      return {
        'success': success,
        'duration': duration.inSeconds,
        'timestamp': endTime.toIso8601String(),
      };
    } catch (e) {
      debugPrint('Manual backup error: $e');
      return {
        'success': false,
        'error': e.toString(),
        'timestamp': DateTime.now().toIso8601String(),
      };
    }
  }
}

