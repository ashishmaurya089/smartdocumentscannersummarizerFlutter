class DocumentModel {
  final String? id;
  final String userId;
  final String? imagePath;
  final String ocrText;
  final Map<String, dynamic> aiSummary;
  final DateTime createdAt;
  final String? title;
  final String? documentType;
  final String? vendorName;
  final double? totalAmount;
  final double? taxAmount;
  final String? currency;
  final DateTime? documentDate;
  final List<String> tags;

  DocumentModel({
    this.id,
    required this.userId,
    this.imagePath,
    required this.ocrText,
    required this.aiSummary,
    required this.createdAt,
    this.title,
    this.documentType,
    this.vendorName,
    this.totalAmount,
    this.taxAmount,
    this.currency,
    this.documentDate,
    this.tags = const [],
  });

  factory DocumentModel.fromJson(Map<String, dynamic> json) {
    // Handle createdAt - can be DateTime, Timestamp, or String
    DateTime parseCreatedAt(dynamic value) {
      if (value == null) return DateTime.now();
      if (value is DateTime) return value;
      if (value is String) {
        try {
          return DateTime.parse(value);
        } catch (e) {
          return DateTime.now();
        }
      }
      // Firestore Timestamp
      try {
        return value.toDate();
      } catch (e) {
        return DateTime.now();
      }
    }

    // Handle documentDate
    DateTime? parseDocumentDate(dynamic value) {
      if (value == null) return null;
      if (value is DateTime) return value;
      if (value is String) {
        try {
          return DateTime.parse(value);
        } catch (e) {
          return null;
        }
      }
      try {
        return value.toDate();
      } catch (e) {
        return null;
      }
    }

    return DocumentModel(
      id: json['id']?.toString(),
      userId: json['userId']?.toString() ?? 'guest',
      imagePath: json['imagePath']?.toString(),
      ocrText: json['ocrText']?.toString() ?? '',
      aiSummary: json['aiSummary'] is Map ? Map<String, dynamic>.from(json['aiSummary']) : {},
      createdAt: parseCreatedAt(json['createdAt']),
      title: json['title']?.toString(),
      documentType: json['documentType']?.toString(),
      vendorName: json['vendorName']?.toString(),
      totalAmount: json['totalAmount'] != null ? (json['totalAmount'] is num ? json['totalAmount'].toDouble() : double.tryParse(json['totalAmount'].toString())) : null,
      taxAmount: json['taxAmount'] != null ? (json['taxAmount'] is num ? json['taxAmount'].toDouble() : double.tryParse(json['taxAmount'].toString())) : null,
      currency: json['currency']?.toString(),
      documentDate: parseDocumentDate(json['documentDate']),
      tags: json['tags'] != null ? List<String>.from(json['tags']) : [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'userId': userId,
      'imagePath': imagePath,
      'ocrText': ocrText,
      'aiSummary': aiSummary,
      'createdAt': createdAt.toIso8601String(),
      'title': title,
      'documentType': documentType,
      'vendorName': vendorName,
      'totalAmount': totalAmount,
      'taxAmount': taxAmount,
      'currency': currency,
      'documentDate': documentDate?.toIso8601String(),
      'tags': tags,
    };
  }
}

