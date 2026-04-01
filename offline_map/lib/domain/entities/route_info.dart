import 'package:maplibre_gl/maplibre_gl.dart';

class RouteInfo {
  final double distanceKm;
  final int durationMinutes;
  final List<LatLng> coordinates;
  final List<String> instructions;

  RouteInfo({
    required this.distanceKm,
    required this.durationMinutes,
    required this.coordinates,
    this.instructions = const [],
  });
}
