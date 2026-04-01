import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import '../../domain/entities/route_info.dart';
import '../../domain/repositories/routing_repository.dart';

class GraphHopperRepositoryImpl implements IRoutingRepository {
  static const platform = MethodChannel('com.mazze.gps/routing');

  @override
  Future<RouteInfo> calculateOfflineRoute(LatLng origin, LatLng destination) async {
    try {
      final String resultJson = await platform.invokeMethod('calculateRoute', {
        'startLat': origin.latitude,
        'startLng': origin.longitude,
        'endLat': destination.latitude,
        'endLng': destination.longitude,
      });

      final decoded = jsonDecode(resultJson);
      final double distanceMeters = decoded['distance']?.toDouble() ?? 0.0;
      final double timeInMs = decoded['time']?.toDouble() ?? 0.0;
      
      final pointsList = decoded['points'] as List<dynamic>? ?? [];
      final coordinates = pointsList.map((p) {
        final coords = p as List<dynamic>;
        return LatLng(coords[1].toDouble(), coords[0].toDouble());
      }).toList();

      final instrsList = decoded['instructions'] as List<dynamic>? ?? [];
      final instructions = instrsList.map((i) => i.toString()).toList();

      return RouteInfo(
        distanceKm: distanceMeters / 1000.0,
        durationMinutes: (timeInMs / 60000.0).round(),
        coordinates: coordinates,
        instructions: instructions,
      );
    } catch (e) {
      print("CRITICAL NATIVE GRAPHHOPPER ERROR: \$e");
      return RouteInfo(distanceKm: 0, durationMinutes: 0, coordinates: []);
    }
  }
}
