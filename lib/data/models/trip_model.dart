class TripModel {
  final String? id;
  final String userId;
  final DateTime startTime;
  final DateTime? endTime;
  final double distance; // in km
  final Duration duration;
  final List<Map<String, double>> path; // [{lat: x, lng: y}, ...]
  final DateTime createdAt;
  final bool isAutoTracked;

  TripModel({
    this.id,
    required this.userId,
    required this.startTime,
    this.endTime,
    required this.distance,
    required this.duration,
    this.path = const [],
    required this.createdAt,
    this.isAutoTracked = false,
  });

  factory TripModel.fromJson(Map<String, dynamic> json) {
    return TripModel(
      id: json['id'],
      userId: json['userId'],
      startTime: json['startTime']?.toDate() ?? DateTime.now(),
      endTime: json['endTime']?.toDate(),
      distance: json['distance']?.toDouble() ?? 0.0,
      duration: Duration(seconds: json['duration'] ?? 0),
      path: List<Map<String, double>>.from(json['path'] ?? []),
      createdAt: json['createdAt']?.toDate() ?? DateTime.now(),
      isAutoTracked: json['isAutoTracked'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'startTime': startTime,
      'endTime': endTime,
      'distance': distance,
      'duration': duration.inSeconds,
      'path': path,
      'createdAt': createdAt,
      'isAutoTracked': isAutoTracked,
    };
  }
}

