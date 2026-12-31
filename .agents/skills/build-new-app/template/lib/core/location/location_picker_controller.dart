import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import 'location_service.dart';
import 'picked_location.dart';

class LocationPickerController {
  LocationPickerController({
    required LatLng start,
    this.service = const LocationService(),
  }) : point = ValueNotifier(start);

  final LocationService service;
  final ValueNotifier<LatLng> point;
  GoogleMapController? _map;
  bool _disposed = false;

  void onMapCreated(GoogleMapController map) => _map = map;

  void select(LatLng value) => point.value = value;

  /// False when the phone's place is not available.
  Future<bool> goToCurrent() async {
    final before = point.value;
    final current = await service.current();
    if (_disposed) return true;
    if (current == null) return false;
    // The user picked a point while the phone was still looking.
    if (point.value != before) return true;
    point.value = current;
    unawaited(_map?.animateCamera(CameraUpdate.newLatLngZoom(current, 16)));
    return true;
  }

  Future<PickedLocation> confirm(Locale locale) async {
    final position = point.value;
    return PickedLocation(
      position: position,
      address: await service.addressOf(position, locale),
    );
  }

  /// `GoogleMap` disposes its own controller.
  void dispose() {
    _disposed = true;
    point.dispose();
  }
}
