import 'package:maplibre_gl/maplibre_gl.dart';
import '../entities/route_info.dart';

abstract class IRoutingRepository {
  Future<RouteInfo> calculateOfflineRoute(LatLng origin, LatLng destination);
}
