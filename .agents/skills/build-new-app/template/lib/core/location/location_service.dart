import 'dart:ui';

import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class LocationService {
  const LocationService();

  /// The phone's place, or null when it is off, refused, or takes too long.
  /// Asks for the permission, so call it from a tap and not on opening.
  Future<LatLng?> current() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission != LocationPermission.always &&
          permission != LocationPermission.whileInUse) {
        return null;
      }
      final place = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          timeLimit: Duration(seconds: 15),
        ),
      );
      return LatLng(place.latitude, place.longitude);
    } on Object {
      return null;
    }
  }

  /// The phone's own geocoder: it can be missing or offline, and the point is
  /// still good without a name.
  Future<String> addressOf(LatLng point, Locale locale) async {
    final fallback =
        '${point.latitude.toStringAsFixed(5)}, '
        '${point.longitude.toStringAsFixed(5)}';
    try {
      final places = await Geocoding(locale: locale)
          .placemarkFromCoordinates(point.latitude, point.longitude)
          .timeout(const Duration(seconds: 10));
      if (places.isEmpty) return fallback;
      final place = places.first;
      final parts = {
        place.street,
        place.subLocality,
        place.locality,
        place.administrativeArea,
      }.nonNulls.where((part) => part.isNotEmpty);
      if (parts.isEmpty) return fallback;
      return parts.join(locale.languageCode == 'ar' ? '، ' : ', ');
    } on Object {
      return fallback;
    }
  }
}
