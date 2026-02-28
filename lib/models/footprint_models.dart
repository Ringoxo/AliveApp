enum FootprintTimePreset { all, today, sevenDays, month, custom }

class FootprintTimeFilter {
  const FootprintTimeFilter({
    required this.preset,
    this.customStart,
    this.customEnd,
  });

  final FootprintTimePreset preset;
  final DateTime? customStart;
  final DateTime? customEnd;

  static const FootprintTimeFilter all = FootprintTimeFilter(
    preset: FootprintTimePreset.all,
  );

  String get label {
    switch (preset) {
      case FootprintTimePreset.all:
        return '全部时间';
      case FootprintTimePreset.today:
        return '今天';
      case FootprintTimePreset.sevenDays:
        return '近7天';
      case FootprintTimePreset.month:
        return '本月';
      case FootprintTimePreset.custom:
        if (customStart == null || customEnd == null) {
          return '自定义';
        }
        return '${customStart!.month}/${customStart!.day}-${customEnd!.month}/${customEnd!.day}';
    }
  }

  bool includes(DateTime date) {
    final DateTime now = DateTime.now();
    switch (preset) {
      case FootprintTimePreset.all:
        return true;
      case FootprintTimePreset.today:
        return date.year == now.year &&
            date.month == now.month &&
            date.day == now.day;
      case FootprintTimePreset.sevenDays:
        return date.isAfter(now.subtract(const Duration(days: 7)));
      case FootprintTimePreset.month:
        return date.year == now.year && date.month == now.month;
      case FootprintTimePreset.custom:
        if (customStart == null || customEnd == null) {
          return true;
        }
        return (date.isAfter(customStart!) || _sameDay(date, customStart!)) &&
            (date.isBefore(customEnd!) || _sameDay(date, customEnd!));
    }
  }

  static bool _sameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}

class CityFootprintSummary {
  const CityFootprintSummary({
    required this.cityName,
    required this.eventCount,
    required this.photoCount,
    required this.lastVisitAt,
  });

  final String cityName;
  final int eventCount;
  final int photoCount;
  final DateTime lastVisitAt;
}

class TrackPoint {
  const TrackPoint({
    required this.lat,
    required this.lng,
    required this.timestamp,
  });

  final double lat;
  final double lng;
  final DateTime timestamp;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'lat': lat,
      'lng': lng,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory TrackPoint.fromJson(Map<String, dynamic> json) {
    return TrackPoint(
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }
}

class TrackSession {
  const TrackSession({
    required this.id,
    required this.startAt,
    required this.points,
    this.endAt,
    this.associatedMemoryEventId,
  });

  final String id;
  final DateTime startAt;
  final DateTime? endAt;
  final List<TrackPoint> points;
  final String? associatedMemoryEventId;

  bool get isRecording => endAt == null;

  TrackSession copyWith({
    DateTime? endAt,
    List<TrackPoint>? points,
    String? associatedMemoryEventId,
  }) {
    return TrackSession(
      id: id,
      startAt: startAt,
      endAt: endAt ?? this.endAt,
      points: points ?? this.points,
      associatedMemoryEventId:
          associatedMemoryEventId ?? this.associatedMemoryEventId,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'startAt': startAt.toIso8601String(),
      'endAt': endAt?.toIso8601String(),
      'points': points.map((TrackPoint point) => point.toJson()).toList(),
      'associatedMemoryEventId': associatedMemoryEventId,
    };
  }

  factory TrackSession.fromJson(Map<String, dynamic> json) {
    final List<dynamic> rawPoints =
        json['points'] as List<dynamic>? ?? <dynamic>[];
    return TrackSession(
      id: json['id'] as String,
      startAt: DateTime.parse(json['startAt'] as String),
      endAt: json['endAt'] == null
          ? null
          : DateTime.parse(json['endAt'] as String),
      points: rawPoints
          .map((dynamic item) =>
              TrackPoint.fromJson(item as Map<String, dynamic>))
          .toList(),
      associatedMemoryEventId: json['associatedMemoryEventId'] as String?,
    );
  }
}
