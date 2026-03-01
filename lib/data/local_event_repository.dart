import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/footprint_models.dart';
import '../models/memory_event.dart';

class LocalEventRepository {
  LocalEventRepository(this._preferences);

  final SharedPreferences _preferences;

  static const String _eventsKey = 'alive.events';
  static const String _simulateOfflineKey = 'alive.simulateOffline';
  static const String _recommendLocalOnlyKey = 'alive.recommendLocalOnly';
  static const String _trackSessionsKey = 'alive.trackSessions';
  static const String _memoriesSearchKey = 'alive.memories.search';
  static const String _memoriesFilterKey = 'alive.memories.filter';
  static const String _memoriesSortKey = 'alive.memories.sort';
  static const String _glmApiKey = 'alive.glm.apiKey';
  static const String _aiVisibleKey = 'alive.ai.visible';
  static const String _aiThinkingKey = 'alive.ai.thinking';

  Future<List<MemoryEvent>> loadEvents() async {
    final String? raw = _preferences.getString(_eventsKey);
    if (raw == null) {
      final List<MemoryEvent> seeded = _seedData();
      await saveEvents(seeded);
      return seeded;
    }

    final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((dynamic item) =>
            MemoryEvent.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveEvents(List<MemoryEvent> events) async {
    final String encoded = jsonEncode(
      events.map((MemoryEvent event) => event.toJson()).toList(),
    );
    await _preferences.setString(_eventsKey, encoded);
  }

  bool loadSimulateOffline() =>
      _preferences.getBool(_simulateOfflineKey) ?? false;

  Future<void> saveSimulateOffline(bool value) async {
    await _preferences.setBool(_simulateOfflineKey, value);
  }

  bool loadRecommendLocalOnly() =>
      _preferences.getBool(_recommendLocalOnlyKey) ?? true;

  Future<void> saveRecommendLocalOnly(bool value) async {
    await _preferences.setBool(_recommendLocalOnlyKey, value);
  }

  String loadMemoriesSearchKeyword() =>
      _preferences.getString(_memoriesSearchKey) ?? '';

  Future<void> saveMemoriesSearchKeyword(String value) async {
    await _preferences.setString(_memoriesSearchKey, value);
  }

  String loadMemoriesFilter() =>
      _preferences.getString(_memoriesFilterKey) ?? 'all';

  Future<void> saveMemoriesFilter(String value) async {
    await _preferences.setString(_memoriesFilterKey, value);
  }

  String loadMemoriesSort() =>
      _preferences.getString(_memoriesSortKey) ?? 'newest';

  Future<void> saveMemoriesSort(String value) async {
    await _preferences.setString(_memoriesSortKey, value);
  }

  String loadGlmApiKey() => _preferences.getString(_glmApiKey) ?? '';

  Future<void> saveGlmApiKey(String value) async {
    await _preferences.setString(_glmApiKey, value);
  }

  bool loadAiVisible() => _preferences.getBool(_aiVisibleKey) ?? true;

  Future<void> saveAiVisible(bool value) async {
    await _preferences.setBool(_aiVisibleKey, value);
  }

  bool loadAiThinkingEnabled() => _preferences.getBool(_aiThinkingKey) ?? false;

  Future<void> saveAiThinkingEnabled(bool value) async {
    await _preferences.setBool(_aiThinkingKey, value);
  }

  Future<List<TrackSession>> loadTrackSessions() async {
    final String? raw = _preferences.getString(_trackSessionsKey);
    if (raw == null) {
      return <TrackSession>[];
    }
    final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((dynamic item) =>
            TrackSession.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveTrackSessions(List<TrackSession> sessions) async {
    final String encoded = jsonEncode(
      sessions.map((TrackSession session) => session.toJson()).toList(),
    );
    await _preferences.setString(_trackSessionsKey, encoded);
  }

  List<MemoryEvent> _seedData() {
    final DateTime now = DateTime.now();
    return <MemoryEvent>[
      MemoryEvent(
        id: 'e01',
        title: '西湖周末漫步',
        startAt: DateTime(now.year, now.month, now.day - 5, 10),
        endAt: DateTime(now.year, now.month, now.day - 5, 19),
        locationName: '杭州',
        photoCount: 43,
        availability: AssetAvailability.local,
      ),
      MemoryEvent(
        id: 'e02',
        title: '深夜江边散步',
        startAt: DateTime(now.year, now.month, now.day - 2, 21),
        endAt: DateTime(now.year, now.month, now.day - 2, 23),
        locationName: '上海外滩',
        photoCount: 12,
        availability: AssetAvailability.cloudOnly,
      ),
      MemoryEvent(
        id: 'e03',
        title: '家人晚餐时光',
        startAt: DateTime(now.year - 1, now.month, now.day, 18),
        endAt: DateTime(now.year - 1, now.month, now.day, 21),
        locationName: '南京',
        photoCount: 26,
        availability: AssetAvailability.local,
        isFavorite: true,
        note: '原本只是普通晚餐，最后变成了很久很暖的一次聊天。',
      ),
      MemoryEvent(
        id: 'e04',
        title: '重返旧校园',
        startAt: DateTime(now.year - 2, 4, 11, 9),
        endAt: DateTime(now.year - 2, 4, 11, 16),
        locationName: '武汉',
        photoCount: 31,
        availability: AssetAvailability.missing,
      ),
      MemoryEvent(
        id: 'g01',
        title: '厦门两日游攻略',
        startAt: DateTime(now.year, now.month + 1, 12, 9),
        endAt: DateTime(now.year, now.month + 1, 13, 21),
        locationName: '厦门',
        photoCount: 0,
        availability: AssetAvailability.local,
        cardMode: CardMode.guide,
        planItems: <GuidePlanItem>[
          GuidePlanItem(
            id: 'g01-p1',
            title: '南普陀寺晨游',
            category: '景点',
            isCompleted: true,
            note: '建议 8 点前到，避开高峰。',
            photoNotes: <String>['寺庙山门', '寺内远眺海景'],
          ),
          GuidePlanItem(
            id: 'g01-p2',
            title: '沙茶面老店',
            category: '美食',
            note: '午饭可安排，关注排队时间。',
          ),
        ],
      ),
    ];
  }
}
