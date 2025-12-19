import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/activity_model.dart';
import '../services/firebase_service.dart';
import '../constants/app_constants.dart';
import '../utils/hive_helper.dart';

class ActivityService {
  // Log an activity
  static Future<void> logActivity(ActivityModel activity) async {
    try {
      // Ensure Hive boxes are open
      if (!HiveHelper.userBox.isOpen) {
        await HiveHelper.openBoxes();
      }

      final activityData = activity.toJson();
      activityData['id'] = activity.id ?? const Uuid().v4();
      // Ensure timestamp is in ISO format for consistency
      if (activityData['timestamp'] is DateTime) {
        activityData['timestamp'] = (activityData['timestamp'] as DateTime).toIso8601String();
      }

      // Save locally
      if (FirebaseService.isAuthenticated) {
        try {
          if (!Hive.isBoxOpen(HiveHelper.userBoxName)) {
            await HiveHelper.openBoxes();
          }
          final userBox = HiveHelper.userBox;
          final existingActivitiesRaw = userBox.get('activities', defaultValue: <dynamic>[]);
          
          // Convert to proper type - handle Map<dynamic, dynamic>
          final List<Map<String, dynamic>> activities = existingActivitiesRaw
              .map<Map<String, dynamic>>((item) {
                if (item is Map) {
                  return Map<String, dynamic>.from(item);
                }
                return <String, dynamic>{};
              })
              .where((Map<String, dynamic> item) => item.isNotEmpty)
              .toList();
          
          activities.insert(0, activityData); // Add to beginning
          await userBox.put('activities', activities);
        } catch (e) {
          // Continue even if local save fails
        }
      } else {
        try {
          if (!Hive.isBoxOpen(HiveHelper.guestBoxName)) {
            await HiveHelper.openBoxes();
          }
          final guestBox = HiveHelper.guestBox;
          final existingActivitiesRaw = guestBox.get('activities', defaultValue: <dynamic>[]);
          
          // Convert to proper type - handle Map<dynamic, dynamic>
          final List<Map<String, dynamic>> activities = existingActivitiesRaw
              .map<Map<String, dynamic>>((item) {
                if (item is Map) {
                  return Map<String, dynamic>.from(item);
                }
                return <String, dynamic>{};
              })
              .where((Map<String, dynamic> item) => item.isNotEmpty)
              .toList();
          
          activities.insert(0, activityData);
          await guestBox.put('activities', activities);
        } catch (e) {
          // Continue even if local save fails
        }
      }

      // Save to Firestore if authenticated
      if (FirebaseService.isAuthenticated) {
        try {
          await FirebaseService.firestore
              .collection(AppConstants.activitiesCollection)
              .add({
            ...activityData,
            'userId': FirebaseService.currentUser!.uid,
            'createdAt': FieldValue.serverTimestamp(),
          });
        } catch (e) {
          // Continue even if cloud save fails
        }
      }
    } catch (e) {
      // Log error but don't throw - activities should never block main flow
    }
  }

  // Get all activities
  static Future<List<ActivityModel>> getAllActivities() async {
    final List<ActivityModel> activities = [];

    try {
      // Get from local storage
      if (FirebaseService.isAuthenticated) {
        try {
          if (Hive.isBoxOpen(HiveHelper.userBoxName)) {
            final userBox = HiveHelper.userBox;
            final existingActivitiesRaw = userBox.get('activities', defaultValue: <dynamic>[]);
            
            // Convert to proper type - handle Map<dynamic, dynamic>
            final List<Map<String, dynamic>> localActivities = existingActivitiesRaw
                .map<Map<String, dynamic>>((item) {
                  if (item is Map) {
                    return Map<String, dynamic>.from(item);
                  }
                  return <String, dynamic>{};
                })
                .where((Map<String, dynamic> item) => item.isNotEmpty)
                .toList();
            
            for (var activityData in localActivities) {
              try {
                final activity = ActivityModel.fromJson(activityData);
                if (activity.id != null) {
                  activities.add(activity);
                }
              } catch (e) {
                continue;
              }
            }
          }
        } catch (e) {
          // Continue with empty list if local read fails
        }
      } else {
        try {
          if (Hive.isBoxOpen(HiveHelper.guestBoxName)) {
            final guestBox = HiveHelper.guestBox;
            final existingActivitiesRaw = guestBox.get('activities', defaultValue: <dynamic>[]);
            
            // Convert to proper type - handle Map<dynamic, dynamic>
            final List<Map<String, dynamic>> localActivities = existingActivitiesRaw
                .map<Map<String, dynamic>>((item) {
                  if (item is Map) {
                    return Map<String, dynamic>.from(item);
                  }
                  return <String, dynamic>{};
                })
                .where((Map<String, dynamic> item) => item.isNotEmpty)
                .toList();
            
            for (var activityData in localActivities) {
              try {
                final activity = ActivityModel.fromJson(activityData);
                if (activity.id != null) {
                  activities.add(activity);
                }
              } catch (e) {
                continue;
              }
            }
          }
        } catch (e) {
          // Continue with empty list if local read fails
        }
      }

      // Get from Firestore if authenticated
      if (FirebaseService.isAuthenticated) {
        try {
          final userId = FirebaseService.currentUser!.uid;
          final snapshot = await FirebaseService.firestore
              .collection(AppConstants.activitiesCollection)
              .where('userId', isEqualTo: userId)
              .orderBy('timestamp', descending: true)
              .limit(100)
              .get();

          final cloudActivities = snapshot.docs.map((doc) {
            try {
              final data = doc.data();
              data['id'] = doc.id;
              // Convert timestamp to DateTime if it's a Timestamp
              if (data['timestamp'] != null && data['timestamp'].runtimeType.toString().contains('Timestamp')) {
                data['timestamp'] = data['timestamp'].toDate().toIso8601String();
              }
              return ActivityModel.fromJson(data);
            } catch (e) {
              // Skip invalid activities
              return null;
            }
          }).whereType<ActivityModel>().toList();

          // Merge and deduplicate by checking ID and timestamp
          for (var cloudActivity in cloudActivities) {
            final exists = activities.any((a) {
              // Match by ID if both have IDs
              if (a.id != null && cloudActivity.id != null && a.id == cloudActivity.id) {
                return true;
              }
              // Match by timestamp and type if IDs don't match
              return a.timestamp.difference(cloudActivity.timestamp).inSeconds.abs() < 5 &&
                     a.type == cloudActivity.type;
            });
            if (!exists) {
              activities.add(cloudActivity);
            }
          }
        } catch (e) {
          // Continue with local activities - orderBy might fail if no index
          try {
            final userId = FirebaseService.currentUser!.uid;
            final snapshot = await FirebaseService.firestore
                .collection(AppConstants.activitiesCollection)
                .where('userId', isEqualTo: userId)
                .limit(100)
                .get();

            final cloudActivities = snapshot.docs.map((doc) {
              try {
                final data = doc.data();
                data['id'] = doc.id;
                if (data['timestamp'] != null && data['timestamp'].runtimeType.toString().contains('Timestamp')) {
                  data['timestamp'] = data['timestamp'].toDate().toIso8601String();
                }
                return ActivityModel.fromJson(data);
              } catch (e) {
                return null;
              }
            }).whereType<ActivityModel>().toList();

            for (var cloudActivity in cloudActivities) {
              final exists = activities.any((a) {
                if (a.id != null && cloudActivity.id != null && a.id == cloudActivity.id) {
                  return true;
                }
                return a.timestamp.difference(cloudActivity.timestamp).inSeconds.abs() < 5 &&
                       a.type == cloudActivity.type;
              });
              if (!exists) {
                activities.add(cloudActivity);
              }
            }
          } catch (e2) {
            // Continue with local activities only
          }
        }
      }
    } catch (e) {
      // Return empty list if error
    }

    // Sort by timestamp
    activities.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return activities;
  }

  // Get activities by type
  static Future<List<ActivityModel>> getActivitiesByType(ActivityType type) async {
    final allActivities = await getAllActivities();
    return allActivities.where((a) => a.type == type).toList();
  }

  // Delete activity
  static Future<void> deleteActivity(String activityId) async {
    try {
      // Delete from local
      if (FirebaseService.isAuthenticated) {
        if (Hive.isBoxOpen(HiveHelper.userBoxName)) {
          final userBox = HiveHelper.userBox;
          final existingActivitiesRaw = userBox.get('activities', defaultValue: <dynamic>[]);
          
          // Convert to proper type
          final List<Map<String, dynamic>> activities = existingActivitiesRaw
              .map<Map<String, dynamic>>((item) {
                if (item is Map) {
                  return Map<String, dynamic>.from(item);
                }
                return <String, dynamic>{};
              })
              .where((Map<String, dynamic> item) => item.isNotEmpty)
              .toList();
          
          activities.removeWhere((Map<String, dynamic> a) => a['id'] == activityId);
          await userBox.put('activities', activities);
        }
      } else {
        if (Hive.isBoxOpen(HiveHelper.guestBoxName)) {
          final guestBox = HiveHelper.guestBox;
          final existingActivitiesRaw = guestBox.get('activities', defaultValue: <dynamic>[]);
          
          // Convert to proper type
          final List<Map<String, dynamic>> activities = existingActivitiesRaw
              .map<Map<String, dynamic>>((item) {
                if (item is Map) {
                  return Map<String, dynamic>.from(item);
                }
                return <String, dynamic>{};
              })
              .where((Map<String, dynamic> item) => item.isNotEmpty)
              .toList();
          
          activities.removeWhere((Map<String, dynamic> a) => a['id'] == activityId);
          await guestBox.put('activities', activities);
        }
      }

      // Delete from cloud
      if (FirebaseService.isAuthenticated) {
        try {
          await FirebaseService.firestore
              .collection(AppConstants.activitiesCollection)
              .doc(activityId)
              .delete();
        } catch (e) {
          // Continue even if cloud delete fails
        }
      }
    } catch (e) {
      throw Exception('Failed to delete activity: $e');
    }
  }

  // Update activity notes
  static Future<void> updateActivityNotes(String activityId, String notes) async {
    try {
      if (FirebaseService.isAuthenticated) {
        if (Hive.isBoxOpen(HiveHelper.userBoxName)) {
          final userBox = HiveHelper.userBox;
          final existingActivitiesRaw = userBox.get('activities', defaultValue: <dynamic>[]);
          
          // Convert to proper type
          final List<Map<String, dynamic>> activities = existingActivitiesRaw
              .map<Map<String, dynamic>>((item) {
                if (item is Map) {
                  return Map<String, dynamic>.from(item);
                }
                return <String, dynamic>{};
              })
              .where((Map<String, dynamic> item) => item.isNotEmpty)
              .toList();
          
          final index = activities.indexWhere((Map<String, dynamic> a) => a['id'] == activityId);
          if (index >= 0) {
            activities[index]['notes'] = notes;
            await userBox.put('activities', activities);
          }
        }
      }

      // Update in cloud
      if (FirebaseService.isAuthenticated) {
        try {
          await FirebaseService.firestore
              .collection(AppConstants.activitiesCollection)
              .doc(activityId)
              .update({'notes': notes});
        } catch (e) {
          // Continue even if cloud update fails
        }
      }
    } catch (e) {
      throw Exception('Failed to update activity notes: $e');
    }
  }
}

