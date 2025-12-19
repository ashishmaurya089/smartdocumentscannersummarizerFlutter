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
    return ExpenseModel(
      id: json['id'],
      userId: json['userId'],
      amount: json['amount']?.toDouble() ?? 0.0,
      category: json['category'] ?? 'Other',
      date: json['date']?.toDate() ?? DateTime.now(),
      notes: json['notes'],
      receiptPath: json['receiptPath'],
      createdAt: json['createdAt']?.toDate() ?? DateTime.now(),
      updatedAt: json['updatedAt']?.toDate(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'amount': amount,
      'category': category,
      'date': date,
      'notes': notes,
      'receiptPath': receiptPath,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }
}

