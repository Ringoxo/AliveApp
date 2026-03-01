import 'package:geocoding/geocoding.dart';
import 'package:photo_manager/photo_manager.dart';

import '../models/memory_event.dart';

class DeviceAlbumService {
  Future<List<MemoryEvent>> loadAlbumEvents() async {
    final PermissionState permission =
        await PhotoManager.requestPermissionExtend();
    if (!permission.isAuth) {
      return <MemoryEvent>[];
    }

    final List<AssetPathEntity> paths = await PhotoManager.getAssetPathList(
      type: RequestType.image,
      onlyAll: true,
      filterOption: FilterOptionGroup(
        orders: <OrderOption>[
          const OrderOption(type: OrderOptionType.createDate, asc: false)
        ],
      ),
    );
    if (paths.isEmpty) {
      return <MemoryEvent>[];
    }

    final List<AssetEntity> assets = await paths.first.getAssetListPaged(
      page: 0,
      size: 600,
    );

    final Map<String, _EventDraft> grouped = <String, _EventDraft>{};
    for (final AssetEntity asset in assets) {
      final DateTime dt = asset.createDateTime;
      final LatLng? latLng = await asset.latlngAsync();
      final String day =
          '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
      final String areaBucket = latLng == null
          ? 'noloc'
          : '${latLng.latitude.toStringAsFixed(2)}_${latLng.longitude.toStringAsFixed(2)}';
      final String key = '$day-$areaBucket';

      grouped.putIfAbsent(
        key,
        () => _EventDraft(startAt: dt, endAt: dt),
      );

      final _EventDraft draft = grouped[key]!;
      draft.assets.add(asset);
      draft.startAt = draft.startAt.isBefore(dt) ? draft.startAt : dt;
      draft.endAt = draft.endAt.isAfter(dt) ? draft.endAt : dt;

      if (latLng != null) {
        draft.latSum += latLng.latitude;
        draft.lngSum += latLng.longitude;
        draft.locCount += 1;
      }
      if (!await asset.isLocallyAvailable()) {
        draft.hasCloud = true;
      }
    }

    final List<MemoryEvent> events = <MemoryEvent>[];
    for (final MapEntry<String, _EventDraft> entry in grouped.entries) {
      final _EventDraft draft = entry.value;
      if (draft.assets.length < 3) {
        continue;
      }

      final double? centerLat =
          draft.locCount > 0 ? draft.latSum / draft.locCount : null;
      final double? centerLng =
          draft.locCount > 0 ? draft.lngSum / draft.locCount : null;

      final String locationName = await _resolveLocationName(
          centerLat: centerLat, centerLng: centerLng);
      if (locationName == '未命名地点') {
        continue;
      }
      final String title = '$locationName回忆';

      events.add(
        MemoryEvent(
          id: 'assetgrp-${entry.key}',
          title: title,
          startAt: draft.startAt,
          endAt: draft.endAt,
          locationName: locationName,
          photoCount: draft.assets.length,
          assetIds: draft.assets
              .map((AssetEntity asset) => asset.id)
              .where((String id) => id.isNotEmpty)
              .toList(),
          availability: draft.hasCloud
              ? AssetAvailability.cloudOnly
              : AssetAvailability.local,
          centerLat: centerLat,
          centerLng: centerLng,
          cardMode: CardMode.memory,
          note: '',
        ),
      );
    }

    events
        .sort((MemoryEvent a, MemoryEvent b) => b.startAt.compareTo(a.startAt));
    return events.take(120).toList();
  }

  Future<List<String>> loadAssetIdsCreatedBetween({
    required DateTime start,
    required DateTime end,
    int max = 1000,
  }) async {
    final PermissionState permission =
        await PhotoManager.requestPermissionExtend();
    if (!permission.isAuth) {
      return <String>[];
    }

    final List<AssetPathEntity> paths = await PhotoManager.getAssetPathList(
      type: RequestType.image,
      onlyAll: true,
      filterOption: FilterOptionGroup(
        orders: <OrderOption>[
          const OrderOption(type: OrderOptionType.createDate, asc: false)
        ],
      ),
    );
    if (paths.isEmpty) {
      return <String>[];
    }

    final List<AssetEntity> assets = await paths.first.getAssetListPaged(
      page: 0,
      size: max,
    );

    final DateTime min = start.isBefore(end) ? start : end;
    final DateTime maxTime = end.isAfter(start) ? end : start;
    return assets
        .where((AssetEntity asset) {
          final DateTime time = asset.createDateTime;
          return (time.isAfter(min) || _sameMoment(time, min)) &&
              (time.isBefore(maxTime) || _sameMoment(time, maxTime));
        })
        .map((AssetEntity item) => item.id)
        .where((String id) => id.isNotEmpty)
        .toList();
  }

  bool _sameMoment(DateTime a, DateTime b) {
    return a.millisecondsSinceEpoch == b.millisecondsSinceEpoch;
  }

  Future<String> _resolveLocationName({
    required double? centerLat,
    required double? centerLng,
  }) async {
    if (centerLat == null || centerLng == null) {
      return '未命名地点';
    }
    try {
      final List<Placemark> places =
          await placemarkFromCoordinates(centerLat, centerLng);
      if (places.isEmpty) {
        return '未命名地点';
      }
      final Placemark p = places.first;
      final String city = (p.locality ?? '').trim();
      final String sub = (p.subLocality ?? '').trim();
      if (city.isNotEmpty && sub.isNotEmpty) {
        return '$city·$sub';
      }
      if (city.isNotEmpty) {
        return city;
      }
      final String admin = (p.administrativeArea ?? '').trim();
      if (admin.isNotEmpty) {
        return admin;
      }
    } catch (_) {
      // fallback below
    }
    return '未命名地点';
  }
}

class _EventDraft {
  _EventDraft({required this.startAt, required this.endAt});

  DateTime startAt;
  DateTime endAt;
  final List<AssetEntity> assets = <AssetEntity>[];
  double latSum = 0;
  double lngSum = 0;
  int locCount = 0;
  bool hasCloud = false;
}
