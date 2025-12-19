import 'package:hive_flutter/hive_flutter.dart';

class HiveHelper {
  static const String boxName = 'app_storage';
  static const String guestBoxName = 'guest_storage';
  static const String userBoxName = 'user_storage';

  static Future<void> init() async {
    await Hive.initFlutter();
  }

  static Box get box {
    if (!Hive.isBoxOpen(boxName)) {
      throw Exception('Box $boxName is not open. Call openBoxes() first.');
    }
    return Hive.box(boxName);
  }
  
  static Box get guestBox {
    if (!Hive.isBoxOpen(guestBoxName)) {
      throw Exception('Box $guestBoxName is not open. Call openBoxes() first.');
    }
    return Hive.box(guestBoxName);
  }
  
  static Box get userBox {
    if (!Hive.isBoxOpen(userBoxName)) {
      throw Exception('Box $userBoxName is not open. Call openBoxes() first.');
    }
    return Hive.box(userBoxName);
  }

  static Future<void> openBoxes() async {
    // Open main box
    if (!Hive.isBoxOpen(boxName)) {
      try {
        await Hive.openBox(boxName);
      } catch (e) {
        try {
          await Hive.deleteBoxFromDisk(boxName);
          await Hive.openBox(boxName);
        } catch (e2) {
          throw Exception('Failed to open box $boxName: $e2');
        }
      }
    }
    
    // Open guest box
    if (!Hive.isBoxOpen(guestBoxName)) {
      try {
        await Hive.openBox(guestBoxName);
      } catch (e) {
        try {
          await Hive.deleteBoxFromDisk(guestBoxName);
          await Hive.openBox(guestBoxName);
        } catch (e2) {
          throw Exception('Failed to open guest box: $e2');
        }
      }
    }
    
    // Open user box
    if (!Hive.isBoxOpen(userBoxName)) {
      try {
        await Hive.openBox(userBoxName);
      } catch (e) {
        try {
          await Hive.deleteBoxFromDisk(userBoxName);
          await Hive.openBox(userBoxName);
        } catch (e2) {
          throw Exception('Failed to open user box: $e2');
        }
      }
    }
  }

  // Guest data storage
  static Future<void> saveGuestDocument(String id, Map<String, dynamic> data) async {
    try {
      final existingDocsRaw = guestBox.get('documents', defaultValue: <dynamic>[]);
      
      // Convert to proper type - handle Map<dynamic, dynamic>
      final List<Map<String, dynamic>> documents = existingDocsRaw
          .map<Map<String, dynamic>>((item) {
            if (item is Map) {
              return Map<String, dynamic>.from(item);
            }
            return <String, dynamic>{};
          })
          .where((Map<String, dynamic> item) => item.isNotEmpty)
          .toList();
      
      // Check if document already exists
      final existingIndex = documents.indexWhere((d) => d['id'] == id);
      if (existingIndex >= 0) {
        documents[existingIndex] = data;
      } else {
        documents.add(data);
      }
      
      await guestBox.put('documents', documents);
    } catch (e) {
      // If error, try to recreate the list
      await guestBox.put('documents', [data]);
    }
  }

  static List<Map<String, dynamic>> getGuestDocuments() {
    try {
      final existingDocsRaw = guestBox.get('documents', defaultValue: <dynamic>[]);
      
      // Convert to proper type - handle Map<dynamic, dynamic>
      return existingDocsRaw
          .map<Map<String, dynamic>>((item) {
            if (item is Map) {
              return Map<String, dynamic>.from(item);
            }
            return <String, dynamic>{};
          })
          .where((Map<String, dynamic> item) => item.isNotEmpty)
          .toList();
    } catch (e) {
      return <Map<String, dynamic>>[];
    }
  }

  static Future<void> saveGuestExpense(Map<String, dynamic> data) async {
    try {
      final existingExpensesRaw = guestBox.get('expenses', defaultValue: <dynamic>[]);
      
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
      final expenseId = data['id'];
      if (expenseId != null) {
        final existingIndex = expenses.indexWhere((e) => e['id'] == expenseId);
        if (existingIndex >= 0) {
          expenses[existingIndex] = data;
        } else {
          expenses.add(data);
        }
      } else {
        expenses.add(data);
      }
      
      await guestBox.put('expenses', expenses);
    } catch (e) {
      // If error, try to recreate the list
      await guestBox.put('expenses', [data]);
    }
  }

  static List<Map<String, dynamic>> getGuestExpenses() {
    return List<Map<String, dynamic>>.from(
      guestBox.get('expenses', defaultValue: <Map<String, dynamic>>[]),
    );
  }

  static Future<void> clearGuestData() async {
    await guestBox.clear();
  }
}

