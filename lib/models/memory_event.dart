enum AssetAvailability { local, cloudOnly, missing }

enum CardMode { memory, guide }

class GuidePlanItem {
  GuidePlanItem({
    required this.id,
    required this.title,
    required this.category,
    this.isCompleted = false,
    this.note = '',
    List<String>? photoNotes,
  }) : photoNotes = photoNotes ?? <String>[];

  final String id;
  final String title;
  final String category;
  final bool isCompleted;
  final String note;
  final List<String> photoNotes;

  GuidePlanItem copyWith({
    String? title,
    String? category,
    bool? isCompleted,
    String? note,
    List<String>? photoNotes,
  }) {
    return GuidePlanItem(
      id: id,
      title: title ?? this.title,
      category: category ?? this.category,
      isCompleted: isCompleted ?? this.isCompleted,
      note: note ?? this.note,
      photoNotes: photoNotes ?? this.photoNotes,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'category': category,
      'isCompleted': isCompleted,
      'note': note,
      'photoNotes': photoNotes,
    };
  }

  factory GuidePlanItem.fromJson(Map<String, dynamic> json) {
    final List<dynamic> rawPhotos =
        json['photoNotes'] as List<dynamic>? ?? <dynamic>[];
    return GuidePlanItem(
      id: json['id'] as String,
      title: json['title'] as String,
      category: json['category'] as String,
      isCompleted: (json['isCompleted'] as bool?) ?? false,
      note: (json['note'] as String?) ?? '',
      photoNotes: rawPhotos.map((dynamic item) => item.toString()).toList(),
    );
  }
}

class MemoryEvent {
  MemoryEvent({
    required this.id,
    required this.title,
    required this.startAt,
    required this.endAt,
    required this.locationName,
    required this.photoCount,
    required this.availability,
    this.centerLat,
    this.centerLng,
    List<String>? assetIds,
    List<String>? autoExcludedAssetIds,
    List<String>? manualAssetIds,
    this.cardMode = CardMode.memory,
    List<GuidePlanItem>? planItems,
    this.isPhotoRecording = false,
    this.photoRecordingStartedAt,
    this.note = '',
    this.isFavorite = false,
    this.lastEditedAt,
  })  : assetIds = assetIds ?? <String>[],
        autoExcludedAssetIds = autoExcludedAssetIds ?? <String>[],
        manualAssetIds = manualAssetIds ?? <String>[],
        planItems = planItems ?? <GuidePlanItem>[];

  final String id;
  final String title;
  final DateTime startAt;
  final DateTime endAt;
  final String locationName;
  final int photoCount;
  final AssetAvailability availability;
  final double? centerLat;
  final double? centerLng;
  final List<String> assetIds;
  final List<String> autoExcludedAssetIds;
  final List<String> manualAssetIds;
  final CardMode cardMode;
  final List<GuidePlanItem> planItems;
  final bool isPhotoRecording;
  final DateTime? photoRecordingStartedAt;
  final String note;
  final bool isFavorite;
  final DateTime? lastEditedAt;

  bool get hasNote => note.trim().isNotEmpty;

  MemoryEvent copyWith({
    String? title,
    DateTime? startAt,
    DateTime? endAt,
    String? locationName,
    int? photoCount,
    AssetAvailability? availability,
    double? centerLat,
    double? centerLng,
    List<String>? assetIds,
    List<String>? autoExcludedAssetIds,
    List<String>? manualAssetIds,
    CardMode? cardMode,
    List<GuidePlanItem>? planItems,
    bool? isPhotoRecording,
    DateTime? photoRecordingStartedAt,
    bool clearPhotoRecordingStartedAt = false,
    String? note,
    bool? isFavorite,
    DateTime? lastEditedAt,
  }) {
    return MemoryEvent(
      id: id,
      title: title ?? this.title,
      startAt: startAt ?? this.startAt,
      endAt: endAt ?? this.endAt,
      locationName: locationName ?? this.locationName,
      photoCount: photoCount ?? this.photoCount,
      availability: availability ?? this.availability,
      centerLat: centerLat ?? this.centerLat,
      centerLng: centerLng ?? this.centerLng,
      assetIds: assetIds ?? this.assetIds,
      autoExcludedAssetIds: autoExcludedAssetIds ?? this.autoExcludedAssetIds,
      manualAssetIds: manualAssetIds ?? this.manualAssetIds,
      cardMode: cardMode ?? this.cardMode,
      planItems: planItems ?? this.planItems,
      isPhotoRecording: isPhotoRecording ?? this.isPhotoRecording,
      photoRecordingStartedAt: clearPhotoRecordingStartedAt
          ? null
          : (photoRecordingStartedAt ?? this.photoRecordingStartedAt),
      note: note ?? this.note,
      isFavorite: isFavorite ?? this.isFavorite,
      lastEditedAt: lastEditedAt ?? this.lastEditedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'startAt': startAt.toIso8601String(),
      'endAt': endAt.toIso8601String(),
      'locationName': locationName,
      'photoCount': photoCount,
      'availability': availability.name,
      'centerLat': centerLat,
      'centerLng': centerLng,
      'assetIds': assetIds,
      'autoExcludedAssetIds': autoExcludedAssetIds,
      'manualAssetIds': manualAssetIds,
      'cardMode': cardMode.name,
      'planItems':
          planItems.map((GuidePlanItem item) => item.toJson()).toList(),
      'isPhotoRecording': isPhotoRecording,
      'photoRecordingStartedAt': photoRecordingStartedAt?.toIso8601String(),
      'note': note,
      'isFavorite': isFavorite,
      'lastEditedAt': lastEditedAt?.toIso8601String(),
    };
  }

  factory MemoryEvent.fromJson(Map<String, dynamic> json) {
    return MemoryEvent(
      id: json['id'] as String,
      title: json['title'] as String,
      startAt: DateTime.parse(json['startAt'] as String),
      endAt: DateTime.parse(json['endAt'] as String),
      locationName: json['locationName'] as String,
      photoCount: json['photoCount'] as int,
      availability:
          AssetAvailability.values.byName(json['availability'] as String),
      centerLat: (json['centerLat'] as num?)?.toDouble(),
      centerLng: (json['centerLng'] as num?)?.toDouble(),
      assetIds: (json['assetIds'] as List<dynamic>? ?? <dynamic>[])
          .map((dynamic id) => id.toString())
          .toList(),
      autoExcludedAssetIds:
          (json['autoExcludedAssetIds'] as List<dynamic>? ?? <dynamic>[])
              .map((dynamic id) => id.toString())
              .toList(),
      manualAssetIds: (json['manualAssetIds'] as List<dynamic>? ?? <dynamic>[])
          .map((dynamic id) => id.toString())
          .toList(),
      cardMode: json['cardMode'] == null
          ? CardMode.memory
          : CardMode.values.byName(json['cardMode'] as String),
      planItems: (json['planItems'] as List<dynamic>? ?? <dynamic>[])
          .map(
            (dynamic item) =>
                GuidePlanItem.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
      note: (json['note'] as String?) ?? '',
      isPhotoRecording: (json['isPhotoRecording'] as bool?) ?? false,
      photoRecordingStartedAt: json['photoRecordingStartedAt'] != null
          ? DateTime.parse(json['photoRecordingStartedAt'] as String)
          : null,
      isFavorite: (json['isFavorite'] as bool?) ?? false,
      lastEditedAt: json['lastEditedAt'] != null
          ? DateTime.parse(json['lastEditedAt'] as String)
          : null,
    );
  }
}
