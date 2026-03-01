import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../data/local_event_repository.dart';
import '../models/footprint_models.dart';
import '../models/memories_query_models.dart';
import '../models/memory_event.dart';
import '../models/recommendation.dart';
import '../services/device_album_service.dart';
import '../services/glm_chat_service.dart';
import '../services/memory_enrichment_service.dart';
import '../services/recommendation_service.dart';
import '../services/track_recorder_service.dart';

class AliveController extends ChangeNotifier {
  AliveController(
    this._repository,
    this._recommendationService,
    this._trackRecorderService,
    this._deviceAlbumService, {
    this.enableDeviceAlbumSync = true,
    this.memoryEnrichmentService,
    this.glmChatService,
    this.initialGlmApiKey = '',
  });

  final LocalEventRepository _repository;
  final RecommendationService _recommendationService;
  final TrackRecorderService _trackRecorderService;
  final DeviceAlbumService _deviceAlbumService;
  final bool enableDeviceAlbumSync;
  final MemoryEnrichmentService? memoryEnrichmentService;
  final GlmChatService? glmChatService;
  final String initialGlmApiKey;
  String _glmApiKey = '';
  bool _aiVisible = true;
  bool _aiThinkingEnabled = false;

  bool _isInitialized = false;
  bool _isOffline = false;
  bool _recommendLocalOnly = true;
  String _memoriesSearchKeyword = '';
  CardTypeFilter _memoriesCardTypeFilter = CardTypeFilter.all;
  CardSortType _memoriesSortType = CardSortType.newest;
  List<MemoryEvent> _events = <MemoryEvent>[];
  List<Recommendation> _recommendations = <Recommendation>[];
  List<TrackSession> _trackSessions = <TrackSession>[];
  FootprintTimeFilter _footprintTimeFilter = FootprintTimeFilter.all;
  TrackSession? _activeTrackSession;
  StreamSubscription<TrackPoint>? _trackSubscription;

  bool get isInitialized => _isInitialized;
  bool get isOffline => _isOffline;
  bool get recommendLocalOnly => _recommendLocalOnly;
  String get memoriesSearchKeyword => _memoriesSearchKeyword;
  CardTypeFilter get memoriesCardTypeFilter => _memoriesCardTypeFilter;
  CardSortType get memoriesSortType => _memoriesSortType;
  List<MemoryEvent> get events => _events;
  List<Recommendation> get recommendations => _recommendations;
  List<TrackSession> get trackSessions => _trackSessions;
  bool get isTrackRecording => _activeTrackSession != null;
  FootprintTimeFilter get footprintTimeFilter => _footprintTimeFilter;
  TrackSession? get activeTrackSession => _activeTrackSession;
  bool get hasGlmApiKey => _glmApiKey.trim().isNotEmpty;
  String get glmApiKey => _glmApiKey;
  bool get aiFeaturesVisible => _aiVisible;
  bool get aiThinkingEnabled => _aiThinkingEnabled;
  String get glmApiKeyMasked {
    final String value = _glmApiKey.trim();
    if (value.isEmpty) {
      return '未设置';
    }
    if (value.length <= 8) {
      return '${value.substring(0, 2)}***';
    }
    return '${value.substring(0, 4)}***${value.substring(value.length - 4)}';
  }

  List<MemoryEvent> get filteredFootprintEvents {
    return _events
        .where(
            (MemoryEvent event) => _footprintTimeFilter.includes(event.startAt))
        .toList()
      ..sort((MemoryEvent a, MemoryEvent b) => b.startAt.compareTo(a.startAt));
  }

  List<CityFootprintSummary> get cityFootprints {
    final Map<String, List<MemoryEvent>> grouped =
        <String, List<MemoryEvent>>{};
    for (final MemoryEvent event in filteredFootprintEvents) {
      final String city = _cityFromLocation(event.locationName);
      grouped.putIfAbsent(city, () => <MemoryEvent>[]).add(event);
    }

    final List<CityFootprintSummary> summaries =
        grouped.entries.map((MapEntry<String, List<MemoryEvent>> entry) {
      final List<MemoryEvent> cityEvents = entry.value;
      final int photos = cityEvents.fold<int>(
          0, (int sum, MemoryEvent item) => sum + item.photoCount);
      final DateTime latest = cityEvents
          .map((MemoryEvent item) => item.endAt)
          .reduce((DateTime a, DateTime b) => a.isAfter(b) ? a : b);
      return CityFootprintSummary(
        cityName: entry.key,
        eventCount: cityEvents.length,
        photoCount: photos,
        lastVisitAt: latest,
      );
    }).toList();

    summaries.sort((CityFootprintSummary a, CityFootprintSummary b) =>
        b.lastVisitAt.compareTo(a.lastVisitAt));
    return summaries;
  }

  Future<void> initialize() async {
    _events = await _repository.loadEvents();
    _trackSessions = await _repository.loadTrackSessions();
    _isOffline = _repository.loadSimulateOffline();
    _recommendLocalOnly = _repository.loadRecommendLocalOnly();
    _memoriesSearchKeyword = _repository.loadMemoriesSearchKeyword();
    _memoriesCardTypeFilter = _safeCardTypeFilter(
      _repository.loadMemoriesFilter(),
    );
    _memoriesSortType = _safeCardSortType(
      _repository.loadMemoriesSort(),
    );
    _glmApiKey = _repository.loadGlmApiKey().trim();
    _aiVisible = _repository.loadAiVisible();
    _aiThinkingEnabled = _repository.loadAiThinkingEnabled();
    if (_glmApiKey.isEmpty && initialGlmApiKey.trim().isNotEmpty) {
      _glmApiKey = initialGlmApiKey.trim();
      await _repository.saveGlmApiKey(_glmApiKey);
    }

    if (enableDeviceAlbumSync) {
      await syncDeviceAlbumEvents();
    }

    _resumeActiveTrackIfAny();

    _refreshRecommendations();
    _isInitialized = true;
    notifyListeners();
  }

  Future<void> syncDeviceAlbumEvents() async {
    List<MemoryEvent> albumEvents = <MemoryEvent>[];
    try {
      albumEvents = await _deviceAlbumService.loadAlbumEvents();
    } catch (_) {
      return;
    }
    if (albumEvents.isEmpty) {
      return;
    }

    final Map<String, MemoryEvent> previousById = <String, MemoryEvent>{
      for (final MemoryEvent item in _events) item.id: item,
    };

    final List<MemoryEvent> mergedAlbumEvents =
        albumEvents.map((MemoryEvent incoming) {
      final MemoryEvent? existing = previousById[incoming.id];
      if (existing == null) {
        return incoming;
      }

      final Set<String> filteredIncoming = incoming.assetIds.toSet()
        ..removeAll(existing.autoExcludedAssetIds.toSet());
      filteredIncoming.addAll(existing.manualAssetIds);

      return incoming.copyWith(
        title: existing.title,
        note: existing.note,
        isFavorite: existing.isFavorite,
        cardMode: existing.cardMode,
        planItems: existing.planItems,
        lastEditedAt: existing.lastEditedAt,
        autoExcludedAssetIds: existing.autoExcludedAssetIds,
        manualAssetIds: existing.manualAssetIds,
        assetIds: filteredIncoming.toList(),
        photoCount: filteredIncoming.length,
        isPhotoRecording: existing.isPhotoRecording,
        photoRecordingStartedAt: existing.photoRecordingStartedAt,
      );
    }).toList();

    final List<MemoryEvent> manualEvents = _events
        .where((MemoryEvent event) => !event.id.startsWith('assetgrp-'))
        .toList();
    _events = <MemoryEvent>[...manualEvents, ...mergedAlbumEvents]
      ..sort((MemoryEvent a, MemoryEvent b) => b.startAt.compareTo(a.startAt));
    await _repository.saveEvents(_events);
    _refreshRecommendations();
    notifyListeners();
  }

  Future<void> setMemoriesSearchKeyword(String value) async {
    _memoriesSearchKeyword = value;
    await _repository.saveMemoriesSearchKeyword(value);
  }

  Future<void> setMemoriesCardTypeFilter(CardTypeFilter filter) async {
    _memoriesCardTypeFilter = filter;
    await _repository.saveMemoriesFilter(filter.name);
  }

  Future<void> setMemoriesSortType(CardSortType sortType) async {
    _memoriesSortType = sortType;
    await _repository.saveMemoriesSort(sortType.name);
  }

  Future<void> setGlmApiKey(String value) async {
    _glmApiKey = value.trim();
    await _repository.saveGlmApiKey(_glmApiKey);
    notifyListeners();
  }

  Future<void> setAiVisible(bool value) async {
    _aiVisible = value;
    await _repository.saveAiVisible(value);
    notifyListeners();
  }

  Future<void> setAiThinkingEnabled(bool value) async {
    _aiThinkingEnabled = value;
    await _repository.saveAiThinkingEnabled(value);
    notifyListeners();
  }

  CardTypeFilter _safeCardTypeFilter(String value) {
    for (final CardTypeFilter item in CardTypeFilter.values) {
      if (item.name == value) {
        return item;
      }
    }
    return CardTypeFilter.all;
  }

  CardSortType _safeCardSortType(String value) {
    for (final CardSortType item in CardSortType.values) {
      if (item.name == value) {
        return item;
      }
    }
    return CardSortType.newest;
  }

  List<MemoryEvent> eventsByCity(String cityName) {
    return filteredFootprintEvents
        .where((MemoryEvent event) =>
            _cityFromLocation(event.locationName) == cityName)
        .toList();
  }

  Future<void> setFootprintPreset(FootprintTimePreset preset) async {
    _footprintTimeFilter = FootprintTimeFilter(preset: preset);
    notifyListeners();
  }

  Future<void> setFootprintCustomRange(DateTimeRange range) async {
    _footprintTimeFilter = FootprintTimeFilter(
      preset: FootprintTimePreset.custom,
      customStart: range.start,
      customEnd: range.end,
    );
    notifyListeners();
  }

  Future<void> startTrackRecording({String? associatedEventId}) async {
    if (_activeTrackSession != null) {
      return;
    }
    final TrackSession session = TrackSession(
      id: 'track-${DateTime.now().millisecondsSinceEpoch}',
      startAt: DateTime.now(),
      points: <TrackPoint>[],
      associatedMemoryEventId: associatedEventId,
    );
    _activeTrackSession = session;
    _trackSessions = <TrackSession>[session, ..._trackSessions];

    _trackSubscription =
        _trackRecorderService.start().listen((TrackPoint point) {
      if (_activeTrackSession == null) {
        return;
      }
      final List<TrackPoint> updatedPoints =
          List<TrackPoint>.from(_activeTrackSession!.points)..add(point);
      _activeTrackSession =
          _activeTrackSession!.copyWith(points: updatedPoints);
      _trackSessions = _trackSessions.map((TrackSession item) {
        return item.id == _activeTrackSession!.id ? _activeTrackSession! : item;
      }).toList();
      notifyListeners();
    });

    await _repository.saveTrackSessions(_trackSessions);
    notifyListeners();
  }

  Future<void> stopTrackRecording() async {
    if (_activeTrackSession == null) {
      return;
    }
    await _trackSubscription?.cancel();
    final TrackSession finished =
        _activeTrackSession!.copyWith(endAt: DateTime.now());
    _trackSessions = _trackSessions.map((TrackSession item) {
      return item.id == finished.id ? finished : item;
    }).toList();
    _activeTrackSession = null;
    await _repository.saveTrackSessions(_trackSessions);
    notifyListeners();
  }

  bool isEventTrackRecording(String eventId) {
    return _activeTrackSession?.associatedMemoryEventId == eventId;
  }

  List<TrackSession> tracksByEvent(String eventId) {
    return _trackSessions
        .where((TrackSession item) => item.associatedMemoryEventId == eventId)
        .toList()
      ..sort(
          (TrackSession a, TrackSession b) => b.startAt.compareTo(a.startAt));
  }

  Future<void> toggleEventTrackRecording(String eventId) async {
    if (_activeTrackSession != null) {
      if (_activeTrackSession!.associatedMemoryEventId == eventId) {
        await stopTrackRecording();
      }
      return;
    }
    await startTrackRecording(associatedEventId: eventId);
  }

  void _resumeActiveTrackIfAny() {
    TrackSession? active;
    for (final TrackSession item in _trackSessions) {
      if (item.isRecording) {
        active = item;
        break;
      }
    }
    if (active == null) {
      return;
    }
    _activeTrackSession = active;
    _trackSubscription?.cancel();
    _trackSubscription =
        _trackRecorderService.start().listen((TrackPoint point) {
      if (_activeTrackSession == null) {
        return;
      }
      final List<TrackPoint> updatedPoints =
          List<TrackPoint>.from(_activeTrackSession!.points)..add(point);
      _activeTrackSession =
          _activeTrackSession!.copyWith(points: updatedPoints);
      _trackSessions = _trackSessions.map((TrackSession item) {
        return item.id == _activeTrackSession!.id ? _activeTrackSession! : item;
      }).toList();
      notifyListeners();
    });
  }

  Future<void> linkTrackToEvent(String sessionId, String eventId) async {
    _trackSessions = _trackSessions.map((TrackSession item) {
      if (item.id != sessionId) {
        return item;
      }
      return item.copyWith(associatedMemoryEventId: eventId);
    }).toList();
    await _repository.saveTrackSessions(_trackSessions);
    notifyListeners();
  }

  String _cityFromLocation(String locationName) {
    const List<String> cityKeywords = <String>[
      '上海',
      '杭州',
      '南京',
      '武汉',
      '北京',
      '深圳',
      '广州',
      '苏州',
      '成都',
      '重庆',
    ];
    for (final String city in cityKeywords) {
      if (locationName.contains(city)) {
        return city;
      }
    }
    if (locationName.length <= 2) {
      return locationName;
    }
    return locationName.substring(0, 2);
  }

  Future<void> updateEvent(
    String eventId, {
    String? title,
    String? note,
    bool? isFavorite,
    CardMode? cardMode,
    List<GuidePlanItem>? planItems,
  }) async {
    _events = _events.map((MemoryEvent event) {
      if (event.id != eventId) {
        return event;
      }

      return event.copyWith(
        title: title,
        note: note,
        isFavorite: isFavorite,
        cardMode: cardMode,
        planItems: planItems,
        lastEditedAt: DateTime.now(),
      );
    }).toList();

    await _repository.saveEvents(_events);
    _refreshRecommendations();
    notifyListeners();
  }

  Future<void> addPhotosToEvent(String eventId, List<String> assetIds) async {
    final Set<String> incoming =
        assetIds.where((String id) => id.isNotEmpty).toSet();
    if (incoming.isEmpty) {
      return;
    }
    _events = _events.map((MemoryEvent event) {
      if (event.id != eventId) {
        return event;
      }

      final Set<String> nextIds = event.assetIds.toSet()..addAll(incoming);
      final Set<String> nextManual = event.manualAssetIds.toSet()
        ..addAll(incoming);
      final Set<String> nextExcluded = event.autoExcludedAssetIds.toSet()
        ..removeAll(incoming);

      return event.copyWith(
        assetIds: nextIds.toList(),
        manualAssetIds: nextManual.toList(),
        autoExcludedAssetIds: nextExcluded.toList(),
        photoCount: nextIds.length,
        lastEditedAt: DateTime.now(),
      );
    }).toList();

    await _repository.saveEvents(_events);
    _refreshRecommendations();
    notifyListeners();
  }

  Future<void> removePhotoFromEvent(String eventId, String assetId) async {
    if (assetId.isEmpty) {
      return;
    }
    _events = _events.map((MemoryEvent event) {
      if (event.id != eventId) {
        return event;
      }
      final Set<String> nextIds = event.assetIds.toSet()..remove(assetId);
      final Set<String> nextManual = event.manualAssetIds.toSet()
        ..remove(assetId);
      final Set<String> nextExcluded = event.autoExcludedAssetIds.toSet();
      if (event.id.startsWith('assetgrp-')) {
        nextExcluded.add(assetId);
      }
      return event.copyWith(
        assetIds: nextIds.toList(),
        manualAssetIds: nextManual.toList(),
        autoExcludedAssetIds: nextExcluded.toList(),
        photoCount: nextIds.length,
        lastEditedAt: DateTime.now(),
      );
    }).toList();

    await _repository.saveEvents(_events);
    _refreshRecommendations();
    notifyListeners();
  }

  Future<void> startEventPhotoRecording(String eventId) async {
    _events = _events.map((MemoryEvent event) {
      if (event.id != eventId) {
        return event;
      }
      return event.copyWith(
        isPhotoRecording: true,
        photoRecordingStartedAt: DateTime.now(),
        lastEditedAt: DateTime.now(),
      );
    }).toList();
    await _repository.saveEvents(_events);
    notifyListeners();
  }

  Future<void> finishEventPhotoRecording(String eventId) async {
    final MemoryEvent? target = eventById(eventId);
    if (target == null || !target.isPhotoRecording) {
      return;
    }
    await syncEventPhotoRecordingNow(eventId);
    _events = _events.map((MemoryEvent event) {
      if (event.id != eventId) {
        return event;
      }
      return event.copyWith(
        isPhotoRecording: false,
        clearPhotoRecordingStartedAt: true,
        lastEditedAt: DateTime.now(),
      );
    }).toList();

    await _repository.saveEvents(_events);
    _refreshRecommendations();
    notifyListeners();
  }

  Future<int> syncEventPhotoRecordingNow(String eventId) async {
    final MemoryEvent? target = eventById(eventId);
    if (target == null || !target.isPhotoRecording) {
      return 0;
    }
    final DateTime start = target.photoRecordingStartedAt ?? DateTime.now();
    final DateTime end = DateTime.now();
    final List<String> ids =
        await _deviceAlbumService.loadAssetIdsCreatedBetween(
      start: start,
      end: end,
    );

    int added = 0;
    _events = _events.map((MemoryEvent event) {
      if (event.id != eventId) {
        return event;
      }
      final Set<String> beforeIds = event.assetIds.toSet();
      final Set<String> nextIds = event.assetIds.toSet()..addAll(ids);
      final Set<String> nextManual = event.manualAssetIds.toSet()..addAll(ids);
      added = nextIds.length - beforeIds.length;
      return event.copyWith(
        assetIds: nextIds.toList(),
        manualAssetIds: nextManual.toList(),
        photoCount: nextIds.length,
        photoRecordingStartedAt: end,
        lastEditedAt: DateTime.now(),
      );
    }).toList();

    await _repository.saveEvents(_events);
    _refreshRecommendations();
    notifyListeners();
    return added;
  }

  Future<MemoryEvent> createGuideEvent() async {
    final DateTime now = DateTime.now();
    final MemoryEvent guide = MemoryEvent(
      id: 'g-${now.microsecondsSinceEpoch}',
      title: '新的游玩攻略',
      startAt: now,
      endAt: now,
      locationName: '待定地点',
      photoCount: 0,
      availability: AssetAvailability.local,
      cardMode: CardMode.guide,
      planItems: <GuidePlanItem>[
        GuidePlanItem(
          id: 'p-${now.microsecondsSinceEpoch}',
          title: '示例：打卡景点',
          category: '景点',
        ),
      ],
    );
    _events = <MemoryEvent>[guide, ..._events];
    await _repository.saveEvents(_events);
    _refreshRecommendations();
    notifyListeners();
    return guide;
  }

  Future<MemoryEvent> createMemoryEvent() async {
    final DateTime now = DateTime.now();
    final MemoryEvent memory = MemoryEvent(
      id: 'm-${now.microsecondsSinceEpoch}',
      title: '新的回忆卡',
      startAt: now,
      endAt: now,
      locationName: '待定地点',
      photoCount: 0,
      availability: AssetAvailability.local,
      cardMode: CardMode.memory,
      note: '',
    );
    _events = <MemoryEvent>[memory, ..._events];
    await _repository.saveEvents(_events);
    _refreshRecommendations();
    notifyListeners();
    return memory;
  }

  Future<void> deleteEvent(String eventId) async {
    _events = _events.where((MemoryEvent item) => item.id != eventId).toList();
    _trackSessions = _trackSessions.map((TrackSession session) {
      if (session.associatedMemoryEventId == eventId) {
        return session.copyWith(associatedMemoryEventId: null);
      }
      return session;
    }).toList();
    if (_activeTrackSession?.associatedMemoryEventId == eventId) {
      _activeTrackSession =
          _activeTrackSession!.copyWith(associatedMemoryEventId: null);
      _trackSessions = _trackSessions.map((TrackSession item) {
        return item.id == _activeTrackSession!.id ? _activeTrackSession! : item;
      }).toList();
    }
    await _repository.saveEvents(_events);
    await _repository.saveTrackSessions(_trackSessions);
    _refreshRecommendations();
    notifyListeners();
  }

  Future<void> setOffline(bool value) async {
    _isOffline = value;
    await _repository.saveSimulateOffline(value);
    _refreshRecommendations();
    notifyListeners();
  }

  Future<void> setRecommendLocalOnly(bool value) async {
    _recommendLocalOnly = value;
    await _repository.saveRecommendLocalOnly(value);
    _refreshRecommendations();
    notifyListeners();
  }

  MemoryEvent? eventById(String eventId) {
    for (final MemoryEvent event in _events) {
      if (event.id == eventId) {
        return event;
      }
    }
    return null;
  }

  Future<String> generateMemoryNoteFromImage({
    required MemoryEvent event,
    required Uint8List imageBytes,
    required String existingNote,
  }) async {
    final MemoryEnrichmentService? service = memoryEnrichmentService;
    if (service == null) {
      throw StateError('AI 服务未启用。');
    }
    return service.enrichMemoryEvent(
      apiKey: _glmApiKey,
      enableThinking: _aiThinkingEnabled,
      imageBytes: imageBytes,
      event: event,
      existingNote: existingNote,
    );
  }

  Future<String> sendAiChatMessage({
    required String userPrompt,
    required List<GlmChatMessage> history,
  }) async {
    final GlmChatService? service = glmChatService;
    if (service == null) {
      throw StateError('AI 聊天服务未启用。');
    }
    return service.send(
      apiKey: _glmApiKey,
      history: history,
      userPrompt: userPrompt,
      enableThinking: _aiThinkingEnabled,
    );
  }

  Future<String> summarizeMemoryFromPhotoInterpretations({
    required MemoryEvent event,
    required List<String> photoInterpretations,
    required String existingNote,
    ReasoningChunkCallback? onReasoningChunk,
    ShouldCancelCallback? shouldCancel,
  }) async {
    final GlmChatService? service = glmChatService;
    if (service == null) {
      throw StateError('AI 聊天服务未启用。');
    }
    if (photoInterpretations.isEmpty) {
      throw StateError('没有可用于总结的照片解读结果。');
    }

    final StringBuffer details = StringBuffer();
    for (int i = 0; i < photoInterpretations.length; i++) {
      details.writeln('照片${i + 1}解读：${photoInterpretations[i]}');
    }

    final String dateText =
        '${event.startAt.year}-${event.startAt.month.toString().padLeft(2, '0')}-${event.startAt.day.toString().padLeft(2, '0')}';

    final String prompt = '''
请基于多张照片的解读结果，整合生成一段「回忆卡」最终文案。

事件信息：
- 标题：${event.title}
- 地点：${event.locationName}
- 日期：$dateText
- 当前已有笔记：${existingNote.isEmpty ? '（空）' : existingNote}

逐图解读：
${details.toString()}

输出要求：
1. 输出 180~320 字中文，分 2~3 段。
2. 先写可见细节，再自然写感受与故事推进。
3. 语言真实、温暖，不夸张，不编造明确不存在的人名/店名/价格。
4. 只输出最终正文，不要解释过程。
''';

    return service.send(
      apiKey: _glmApiKey,
      history: const <GlmChatMessage>[],
      userPrompt: prompt,
      enableThinking: _aiThinkingEnabled,
      onReasoningChunk: onReasoningChunk,
      shouldCancel: shouldCancel,
    );
  }

  void _refreshRecommendations() {
    _recommendations = _recommendationService.rank(
      _events,
      isOffline: _isOffline,
      recommendLocalOnly: _recommendLocalOnly,
    );
  }

  @override
  void dispose() {
    _trackSubscription?.cancel();
    super.dispose();
  }
}
