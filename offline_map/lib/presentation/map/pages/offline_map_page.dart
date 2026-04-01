import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:get_it/get_it.dart';
import '../../../domain/repositories/map_repository.dart';
import '../../../domain/entities/poi.dart';
import '../../../domain/repositories/poi_repository.dart';
import '../../../domain/repositories/routing_repository.dart';

class OfflineMapPage extends StatefulWidget {
  const OfflineMapPage({super.key});
  @override
  State<OfflineMapPage> createState() => _OfflineMapPageState();
}

class _OfflineMapPageState extends State<OfflineMapPage> {
  MaplibreMapController? mapController;
  String _styleString = '';

  final TextEditingController _searchController = TextEditingController();
  List<Poi> _searchResults = [];
  final _poiRepo = GetIt.instance<IPoiRepository>();
  final _routingRepo = GetIt.instance<IRoutingRepository>();

  bool _isNavigating = false;
  String _routeDistance = '';
  String _routeEta = '';
  String _routeStreet = '';
  int _speedKmh = 0;
  
  MyLocationTrackingMode _trackingMode = MyLocationTrackingMode.none;

  @override
  void initState() {
    super.initState();
    _loadMapStyle();
    _initLocation();
  }

  Future<void> _initLocation() async {
    final status = await Permission.locationWhenInUse.request();
    if (status.isGranted && mounted) {
      setState(() => _trackingMode = MyLocationTrackingMode.tracking);
    }
  }

  Future<void> _loadMapStyle() async {
    final mapRepo = GetIt.instance<IMapRepository>();
    final style = await mapRepo.getOfflineStylePath();
    if (mounted) setState(() => _styleString = style);
  }

  void _onMapCreated(MaplibreMapController controller) {
    mapController = controller;
  }

  void _onSearchChanged(String query) async {
    if (query.isEmpty) {
      setState(() => _searchResults = []);
      return;
    }
    final results = await _poiRepo.searchByName(query);
    setState(() => _searchResults = results);
  }

  void _onPoiSelected(Poi poi) async {
    setState(() {
      _searchResults = [];
      _isNavigating = false;
      _routeDistance = '';
      _routeEta = '';
      _routeStreet = poi.name;
    });
    _searchController.text = poi.name;
    FocusScope.of(context).unfocus();

    final destination = LatLng(poi.lat, poi.lng);
    mapController?.animateCamera(CameraUpdate.newLatLngZoom(destination, 14.5));

    setState(() => _routeDistance = 'Calculando...');

    final myLocation = LatLng(poi.lat - 0.05, poi.lng - 0.05);
    final route = await _routingRepo.calculateOfflineRoute(myLocation, destination);

    setState(() {
      _isNavigating = true;
      _routeDistance = '${route.distanceKm.toStringAsFixed(1)} km';
      _routeEta = '${route.durationMinutes} min';
      _routeStreet = poi.name;
      _speedKmh = 45; // Simulado
    });

    _drawRoute(route.coordinates);
  }

  Future<void> _drawRoute(List<LatLng> coordinates) async {
    if (mapController == null) return;
    try {
      await mapController!.removeLayer('route-layer');
      await mapController!.removeLayer('route-outline');
      await mapController!.removeSource('route-source');
    } catch (_) {}

    final geoJson = {
      'type': 'FeatureCollection',
      'features': [{
        'type': 'Feature',
        'geometry': {
          'type': 'LineString',
          'coordinates': coordinates.map((c) => [c.longitude, c.latitude]).toList(),
        },
        'properties': {}
      }]
    };

    await mapController!.addGeoJsonSource('route-source', geoJson);

    // Capa de sombra (contorno)
    await mapController!.addLineLayer('route-source', 'route-outline',
      const LineLayerProperties(
        lineColor: '#1a1a2e',
        lineWidth: 12.0,
        lineCap: 'round',
        lineJoin: 'round',
      ),
    );

    // Capa principal de la ruta azul
    await mapController!.addLineLayer('route-source', 'route-layer',
      const LineLayerProperties(
        lineColor: '#29ABE2',
        lineWidth: 8.0,
        lineCap: 'round',
        lineJoin: 'round',
      ),
    );
  }

  void _stopNavigation() {
    setState(() {
      _isNavigating = false;
      _routeDistance = '';
      _routeEta = '';
      _routeStreet = '';
      _searchController.clear();
    });
    try {
      mapController?.removeLayer('route-layer');
      mapController?.removeLayer('route-outline');
      mapController?.removeSource('route-source');
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _styleString.isEmpty
          ? const Center(child: CircularProgressIndicator(color: Colors.blueAccent))
          : Stack(
              children: [
                // ── CAPA 1: Mapa ─────────────────────────────────────
                MaplibreMap(
                  styleString: _styleString,
                  onMapCreated: _onMapCreated,
                  initialCameraPosition: const CameraPosition(
                    target: LatLng(40.4168, -3.7038), // Madrid por defecto si no hay GPS
                    zoom: 12.0,
                  ),
                  myLocationEnabled: true,
                  myLocationTrackingMode: _trackingMode,
                  myLocationRenderMode: MyLocationRenderMode.gps, // Pone una flecha 3D de Puntero (Waze-like compass/gps mode)
                ),

                // ── CAPA 2: Panel Superior de Navegación (Waze-like) ──
                if (_isNavigating)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      padding: EdgeInsets.only(
                        top: MediaQuery.of(context).padding.top + 8,
                        left: 16,
                        right: 16,
                        bottom: 16,
                      ),
                      decoration: const BoxDecoration(
                        color: Color(0xFF1F4E78), // Azul oscuro Waze
                        boxShadow: [BoxShadow(color: Colors.black45, blurRadius: 12)],
                      ),
                      child: Row(
                        children: [
                          // Flecha de giro
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white12,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.turn_right_rounded, color: Colors.white, size: 36),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Gira a la derecha en 260 m',
                                    style: TextStyle(color: Colors.white60, fontSize: 12)),
                                Text(
                                  _routeStreet,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          // Botón cancelar
                          GestureDetector(
                            onTap: _stopNavigation,
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.red.withOpacity(0.8),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.close, color: Colors.white, size: 20),
                            ),
                          )
                        ],
                      ),
                    ),
                  )
                else
                  // ── Barra de búsqueda cuando NO navega ─────────────
                  Positioned(
                    top: MediaQuery.of(context).padding.top + 12,
                    left: 16,
                    right: 16,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 12, offset: Offset(0, 4))],
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: _onSearchChanged,
                        style: const TextStyle(color: Colors.black87, fontSize: 15),
                        decoration: const InputDecoration(
                          hintText: '¿A dónde vamos?',
                          hintStyle: TextStyle(color: Colors.grey),
                          prefixIcon: Icon(Icons.search, color: Colors.blueAccent),
                          suffixIcon: Icon(Icons.mic, color: Colors.grey),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        ),
                      ),
                    ),
                  ),

                // ── CAPA 3: Dropdown de resultados ────────────────────
                if (_searchResults.isNotEmpty)
                  Positioned(
                    top: MediaQuery.of(context).padding.top + 75,
                    left: 16,
                    right: 16,
                    child: Material(
                      color: Colors.transparent,
                      child: Container(
                        constraints: const BoxConstraints(maxHeight: 280),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1A1A2E),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 14)],
                        ),
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          shrinkWrap: true,
                          itemCount: _searchResults.length,
                          separatorBuilder: (_, __) => const Divider(color: Colors.white10, height: 1),
                          itemBuilder: (context, index) {
                            final poi = _searchResults[index];
                            return ListTile(
                              leading: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.blueAccent.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(Icons.location_on, color: Colors.blueAccent, size: 20),
                              ),
                              title: Text(poi.name, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
                              subtitle: Text(poi.category, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                              onTap: () => _onPoiSelected(poi),
                            );
                          },
                        ),
                      ),
                    ),
                  ),

                // ── CAPA 4: Panel inferior Waze ────────────────────────
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    padding: EdgeInsets.only(
                      left: 20, right: 20, top: 16,
                      bottom: MediaQuery.of(context).padding.bottom + 16,
                    ),
                    decoration: const BoxDecoration(
                      color: Color(0xFF1A1A2E),
                      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
                      boxShadow: [BoxShadow(color: Colors.black54, blurRadius: 20)],
                    ),
                    child: _isNavigating
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              // Distancia
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(_routeDistance,
                                      style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                                  const Text('Distancia', style: TextStyle(color: Colors.white54, fontSize: 11)),
                                ],
                              ),
                              // ETA central
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(_routeEta,
                                      style: const TextStyle(color: Colors.blueAccent, fontSize: 26, fontWeight: FontWeight.bold)),
                                  const Text('Tiempo estimado', style: TextStyle(color: Colors.white54, fontSize: 11)),
                                ],
                              ),
                              // Velocímetro
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 52, height: 52,
                                    decoration: BoxDecoration(
                                      color: Colors.blueAccent.withOpacity(0.15),
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.blueAccent, width: 2),
                                    ),
                                    child: Center(
                                      child: Text('$_speedKmh',
                                          style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
                                    ),
                                  ),
                                  const Text('km/h', style: TextStyle(color: Colors.white54, fontSize: 11)),
                                ],
                              ),
                            ],
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text('MAZZE GPS', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                                  Text('Modo Offline • Sin conexión', style: TextStyle(color: Colors.white54, fontSize: 12)),
                                ],
                              ),
                              ElevatedButton.icon(
                                onPressed: () {
                                  FocusScope.of(context).requestFocus(FocusNode());
                                  _searchController.clear();
                                  setState(() {});
                                },
                                icon: const Icon(Icons.search, size: 16),
                                label: const Text('Buscar'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blueAccent,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                              )
                            ],
                          ),
                  ),
                ),

                // ── CAPA 5: Botón GPS (recentrar) ─────────────────────
                Positioned(
                  right: 16,
                  bottom: 120,
                  child: FloatingActionButton.small(
                    heroTag: 'gps_btn',
                    backgroundColor: const Color(0xFF1A1A2E),
                    onPressed: () {
                      mapController?.animateCamera(CameraUpdate.zoomIn());
                    },
                    child: const Icon(Icons.my_location, color: Colors.blueAccent),
                  ),
                ),
              ],
            ),
    );
  }
}
