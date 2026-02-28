import 'dart:async';

import 'package:geolocator/geolocator.dart';

import '../models/footprint_models.dart';

class TrackRecorderService {
  Future<bool> ensureLocationPermission() async {
    final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return false;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return false;
    }
    return true;
  }

  Stream<TrackPoint> start() {
    final StreamController<TrackPoint> controller =
        StreamController<TrackPoint>();

    StreamSubscription<Position>? sub;
    () async {
      final bool granted = await ensureLocationPermission();
      if (!granted) {
        await controller.close();
        return;
      }

      const LocationSettings settings = LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5,
      );
      sub = Geolocator.getPositionStream(locationSettings: settings).listen(
        (Position p) {
          controller.add(
            TrackPoint(
              lat: p.latitude,
              lng: p.longitude,
              timestamp: p.timestamp,
            ),
          );
        },
      );
    }();

    controller.onCancel = () async {
      await sub?.cancel();
    };
    return controller.stream;
  }
}
