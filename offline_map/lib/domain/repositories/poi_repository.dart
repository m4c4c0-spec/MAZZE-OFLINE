import '../entities/poi.dart';

abstract class IPoiRepository {
  Future<List<Poi>> searchByName(String query);
  Future<List<Poi>> searchNearby(double lat, double lng, double radiusKm);
}
