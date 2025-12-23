class ExpenseModel {
  final String? id;
  final String userId;
  final double amount;
  final String category;
  final DateTime date;
  final String? notes;
  final String? receiptPath;
  final DateTime createdAt;
  final DateTime? updatedAt;

  ExpenseModel({
    this.id,
    required this.userId,
    required this.amount,
    required this.category,
    required this.date,
    this.notes,
    this.receiptPath,
    required this.createdAt,
    this.updatedAt,
  });

  factory ExpenseModel.fromJson(Map<String, dynamic> json) {
    // Helper function to parse DateTime from various formats
    DateTime _parseDateTime(dynamic value) {
      if (value == null) return DateTime.now();
      
      // If it's a Firestore Timestamp
      if (value.toString().contains('Timestamp')) {
        try {
          return value.toDate();
        } catch (e) {
          // Fall through to other parsing methods
        }
      }
      
      // If it's already a DateTime
      if (value is DateTime) {
        return value;
      }
      
      // If it's a String (ISO format)
      if (value is String) {
        try {
          return DateTime.parse(value);
        } catch (e) {
          return DateTime.now();
        }
      }
      
      // If it's a Map (Firestore Timestamp representation)
      if (value is Map) {
        try {
          if (value['_seconds'] != null) {
            return DateTime.fromMillisecondsSinceEpoch(
              (value['_seconds'] as int) * 1000,
            );
          }
        } catch (e) {
          // Fall through
        }
      }
      
      return DateTime.now();
    }

    return ExpenseModel(
      id: json['id']?.toString(),
      userId: json['userId']?.toString() ?? 'guest',
      amount: json['amount']?.toDouble() ?? 0.0,
      category: json['category']?.toString() ?? 'Other',
      date: _parseDateTime(json['date']),
      notes: json['notes']?.toString(),
      receiptPath: json['receiptPath']?.toString(),
      createdAt: _parseDateTime(json['createdAt']),
      updatedAt: json['updatedAt'] != null ? _parseDateTime(json['updatedAt']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    // Helper function to serialize DateTime
    dynamic _serializeDateTime(DateTime? dateTime) {
      if (dateTime == null) return null;
      // Return ISO string for Hive storage, Firestore will convert it
      return dateTime.toIso8601String();
    }

    final json = <String, dynamic>{
      'id': id,
      'userId': userId,
      'amount': amount,
      'category': category,
      'date': _serializeDateTime(date),
      'notes': notes,
      'receiptPath': receiptPath,
      'createdAt': _serializeDateTime(createdAt),
      'updatedAt': _serializeDateTime(updatedAt),
    };
    
    // Remove null values to keep JSON clean
    json.removeWhere((key, value) => value == null);
    return json;
  }
}

