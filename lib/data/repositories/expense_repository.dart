import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../core/services/firebase_service.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/hive_helper.dart';
import '../models/expense_model.dart';

class ExpenseRepository {
  // Save expense locally
  static Future<void> saveExpenseLocally(ExpenseModel expense) async {
    try {
      // Ensure Hive boxes are initialized and open
      try {
        await HiveHelper.init();
      } catch (e) {
        // Already initialized, continue
      }
      
      try {
        await HiveHelper.openBoxes();
      } catch (e) {
        throw Exception('Failed to open Hive boxes: $e');
      }

      final expenseData = expense.toJson();
      // Ensure ID is always present
      if (expense.id != null && expense.id!.isNotEmpty) {
        expenseData['id'] = expense.id;
      } else if (expenseData['id'] == null || expenseData['id'].toString().isEmpty) {
        expenseData['id'] = DateTime.now().millisecondsSinceEpoch.toString();
      }
      
      if (FirebaseService.isAuthenticated) {
        try {
          if (!Hive.isBoxOpen(HiveHelper.userBoxName)) {
            await HiveHelper.openBoxes();
          }
          
          final userBox = HiveHelper.userBox;
          final existingExpensesRaw = userBox.get('expenses', defaultValue: <dynamic>[]);
          
          // Convert to proper type - handle Map<dynamic, dynamic>
          final List<Map<String, dynamic>> expenses = existingExpensesRaw
              .map<Map<String, dynamic>>((item) {
                if (item is Map) {
                  return Map<String, dynamic>.from(item);
                }
                return <String, dynamic>{};
              })
              .where((Map<String, dynamic> item) => item.isNotEmpty)
              .toList();
          
          // Check if expense already exists
          final existingIndex = expenses.indexWhere((e) => e['id'] == expenseData['id']);
          if (existingIndex >= 0) {
            expenses[existingIndex] = expenseData;
          } else {
            expenses.add(expenseData);
          }
          
          await userBox.put('expenses', expenses);
        } catch (e) {
          throw Exception('Failed to save to user box: $e');
        }
      } else {
        try {
          if (!Hive.isBoxOpen(HiveHelper.guestBoxName)) {
            await HiveHelper.openBoxes();
          }
          await HiveHelper.saveGuestExpense(expenseData);
        } catch (e) {
          throw Exception('Failed to save to guest box: $e');
        }
      }
    } catch (e) {
      throw Exception('Failed to save expense locally: $e');
    }
  }

  // Save expense to Firestore
  static Future<String> saveExpenseToCloud(ExpenseModel expense) async {
    try {
      if (!FirebaseService.isAuthenticated) {
        throw Exception('User not authenticated');
      }

      if (expense.id == null || expense.id!.isEmpty) {
        throw Exception('Expense ID is required');
      }

      final userId = FirebaseService.currentUser!.uid;
      final expenseData = expense.toJson();
      expenseData['userId'] = userId;
      
      // Use the expense ID as the document ID to prevent duplicates
      // Use set with merge to update if exists, create if not
      await FirebaseService.firestore
          .collection(AppConstants.expensesCollection)
          .doc(expense.id)
          .set(expenseData, SetOptions(merge: true));

      return expense.id!;
    } catch (e) {
      throw Exception('Failed to save expense to cloud: $e');
    }
  }

  // Get all expenses
  static Future<List<ExpenseModel>> getAllExpenses() async {
    final List<ExpenseModel> expenses = [];

    try {
      // Ensure Hive boxes are initialized and open
      try {
        await HiveHelper.init();
      } catch (e) {
        // Already initialized, continue
      }
      
      try {
        await HiveHelper.openBoxes();
      } catch (e) {
        // Continue even if boxes can't be opened
      }

      // Get from local
      if (FirebaseService.isAuthenticated) {
        try {
          if (!Hive.isBoxOpen(HiveHelper.userBoxName)) {
            await HiveHelper.openBoxes();
          }
          
          if (Hive.isBoxOpen(HiveHelper.userBoxName)) {
            final userBox = HiveHelper.userBox;
            final existingExpensesRaw = userBox.get('expenses', defaultValue: <dynamic>[]);
            
            // Convert to proper type - handle Map<dynamic, dynamic>
            final List<Map<String, dynamic>> localExpenses = existingExpensesRaw
                .map<Map<String, dynamic>>((item) {
                  if (item is Map) {
                    return Map<String, dynamic>.from(item);
                  }
                  return <String, dynamic>{};
                })
                .where((Map<String, dynamic> item) => item.isNotEmpty)
                .toList();
            
            for (var expenseData in localExpenses) {
              try {
                final expense = ExpenseModel.fromJson(expenseData);
                if (expense.id != null && expense.id!.isNotEmpty) {
                  expenses.add(expense);
                }
              } catch (e) {
                // Skip invalid expenses
                continue;
              }
            }
          }
        } catch (e) {
          // Continue with empty list
        }
      } else {
        try {
          if (!Hive.isBoxOpen(HiveHelper.guestBoxName)) {
            await HiveHelper.openBoxes();
          }
          
          if (Hive.isBoxOpen(HiveHelper.guestBoxName)) {
            final guestExpenses = HiveHelper.getGuestExpenses();
            for (var expenseData in guestExpenses) {
              try {
                // getGuestExpenses already returns Map<String, dynamic>
                final expense = ExpenseModel.fromJson(expenseData);
                if (expense.id != null && expense.id!.isNotEmpty) {
                  expenses.add(expense);
                }
              } catch (e) {
                // Skip invalid expenses
                continue;
              }
            }
          }
        } catch (e) {
          // Continue with empty list
        }
      }

      // Get from cloud
      if (FirebaseService.isAuthenticated) {
        final userId = FirebaseService.currentUser!.uid;
        final snapshot = await FirebaseService.firestore
            .collection(AppConstants.expensesCollection)
            .where('userId', isEqualTo: userId)
            .orderBy('date', descending: true)
            .get();

        final cloudExpenses = snapshot.docs.map((doc) {
          final data = doc.data();
          // Use document ID as the expense ID if not present in data
          if (data['id'] == null || data['id'].toString().isEmpty) {
            data['id'] = doc.id;
          }
          return ExpenseModel.fromJson(data);
        }).toList();

        // Merge cloud expenses with local expenses, avoiding duplicates
        for (var cloudExpense in cloudExpenses) {
          // Check if expense with same ID already exists
          final existingIndex = expenses.indexWhere((e) => 
            e.id != null && 
            cloudExpense.id != null && 
            e.id == cloudExpense.id
          );
          
          if (existingIndex >= 0) {
            // Update existing expense with cloud data (cloud is source of truth)
            expenses[existingIndex] = cloudExpense;
          } else {
            // Add new expense from cloud
            expenses.add(cloudExpense);
          }
          
          // Also save to local to keep in sync
          try {
            await saveExpenseLocally(cloudExpense);
          } catch (e) {
            // Ignore local save errors
          }
        }
      }
    } catch (e) {
      // Return local expenses even if cloud fails
    }

    // Sort expenses by date (newest first)
    expenses.sort((a, b) => b.date.compareTo(a.date));

    return expenses;
  }

  // Delete expense
  static Future<void> deleteExpense(String expenseId) async {
    try {
      if (FirebaseService.isAuthenticated) {
        if (Hive.isBoxOpen(HiveHelper.userBoxName)) {
          final userBox = HiveHelper.userBox;
          final existingExpensesRaw = userBox.get('expenses', defaultValue: <dynamic>[]);
          
          // Convert to proper type
          final List<Map<String, dynamic>> expenses = existingExpensesRaw
              .map<Map<String, dynamic>>((item) {
                if (item is Map) {
                  return Map<String, dynamic>.from(item);
                }
                return <String, dynamic>{};
              })
              .where((Map<String, dynamic> item) => item.isNotEmpty)
              .toList();
          
          expenses.removeWhere((Map<String, dynamic> e) => e['id'] == expenseId);
          await userBox.put('expenses', expenses);
        }
      }

      if (FirebaseService.isAuthenticated) {
        await FirebaseService.firestore
            .collection(AppConstants.expensesCollection)
            .doc(expenseId)
            .delete();
      }
    } catch (e) {
      throw Exception('Failed to delete expense: $e');
    }
  }

  // Get total expenses
  static double getTotalExpenses(List<ExpenseModel> expenses) {
    return expenses.fold(0.0, (sum, expense) => sum + expense.amount);
  }
}


