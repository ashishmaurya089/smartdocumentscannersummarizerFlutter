class ActivityModel {
  final String? id;
  final String userId;
  final ActivityType type;
  final DateTime timestamp;
  final String screenName;
  final Map<String, dynamic> inputData;
  final Map<String, dynamic>? outputData;
  final List<String> attachments; // Paths to images, PDFs, etc.
  final String? notes;

  ActivityModel({
    this.id,
    required this.userId,
    required this.type,
    required this.timestamp,
    required this.screenName,
    required this.inputData,
    this.outputData,
    this.attachments = const [],
    this.notes,
  });

  factory ActivityModel.fromJson(Map<String, dynamic> json) {
    DateTime parseTimestamp(dynamic timestamp) {
      if (timestamp == null) return DateTime.now();
      
      // If it's already a DateTime
      if (timestamp is DateTime) return timestamp;
      
      // If it's a Firestore Timestamp
      if (timestamp.runtimeType.toString().contains('Timestamp')) {
        try {
          return timestamp.toDate();
        } catch (e) {
          // Fall through to string parsing
        }
      }
      
      // If it's a string (ISO format from local storage)
      if (timestamp is String) {
        try {
          return DateTime.parse(timestamp);
        } catch (e) {
          // Fall through to default
        }
      }
      
      return DateTime.now();
    }

    return ActivityModel(
      id: json['id']?.toString(),
      userId: json['userId']?.toString() ?? 'guest',
      type: ActivityType.values.firstWhere(
        (e) => e.toString().split('.').last == json['type'],
        orElse: () => ActivityType.other,
      ),
      timestamp: parseTimestamp(json['timestamp']),
      screenName: json['screenName']?.toString() ?? '',
      inputData: json['inputData'] is Map ? Map<String, dynamic>.from(json['inputData']) : {},
      outputData: json['outputData'] is Map ? Map<String, dynamic>.from(json['outputData']) : null,
      attachments: json['attachments'] != null ? List<String>.from(json['attachments']) : [],
      notes: json['notes']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'userId': userId,
      'type': type.toString().split('.').last,
      'timestamp': timestamp.toIso8601String(),
      'screenName': screenName,
      'inputData': inputData,
      if (outputData != null) 'outputData': outputData,
      'attachments': attachments,
      if (notes != null) 'notes': notes,
    };
  }
}

enum ActivityType {
  scan,
  ocr,
  summary,
  tripStart,
  tripStop,
  expenseAdd,
  expenseEdit,
  pdfExport,
  reportExport,
  payment,
  premiumActivated,
  backup,
  sync,
  other,
}

