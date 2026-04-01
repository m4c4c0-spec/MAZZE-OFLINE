import 'package:flutter/foundation.dart';
import '../../domain/entities/poi.dart';
import '../../domain/repositories/poi_repository.dart';
import '../datasources/sqlite_poi_datasource.dart';

class PoiRepositoryImpl implements IPoiRepository {
  final SqlitePoiDatasource _datasource;

  PoiRepositoryImpl(this._datasource);

  @override
  Future<List<Poi>> searchByName(String query) async {
    if (query.trim().isEmpty) return [];
    
    // Tolerancia a Web: SQFlite nativo falla en Chrome. 
    // Emulamos la búsqueda devolviendo objetos en memoria RAM temporales.
    if (kIsWeb) {
      final mockData = [
        Poi(id: 1, name: 'Torre Eiffel', category: 'Monument', lat: 48.8584, lng: 2.2945),
        Poi(id: 2, name: 'Gasolinera Shell Madrid', category: 'Fuel', lat: 40.4168, lng: -3.7038),
        Poi(id: 3, name: 'Restaurante Central Bogotá', category: 'Food', lat: 4.6097, lng: -74.0817),
        Poi(id: 4, name: 'Estadio Bernabéu', category: 'Sports', lat: 40.4530, lng: -3.6883),
      ];
      return mockData.where((p) => p.name.toLowerCase().contains(query.trim().toLowerCase())).toList();
    }
    
    try {
      final results = await _datasource.searchByName(query.trim());
      return results.map((row) => Poi(
        id: row['id'] as int? ?? 0,
        name: row['name'] as String,
        category: row['category'] as String,
        lat: (row['lat'] as num).toDouble(),
        lng: (row['lng'] as num).toDouble(),
      )).toList();
    } catch (e) {
      print('POI search error: $e');
      return [];
    }
  }

  @override
  Future<List<Poi>> searchNearby(double lat, double lng, double radiusKm) async {
    // Phase 4: Integración del Motor RTree Matemático
    return [];
  }
}
