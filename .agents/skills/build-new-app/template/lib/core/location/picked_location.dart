import 'package:google_maps_flutter/google_maps_flutter.dart';

/// What the location picker returns.
class PickedLocation {
  const PickedLocation({required this.position, required this.address});

  final LatLng position;

  /// The street and city, or the coordinates when the address is unknown.
  final String address;
}
