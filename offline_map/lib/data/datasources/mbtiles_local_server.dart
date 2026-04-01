import 'dart:io';
import 'package:sqflite_sqlcipher/sqflite.dart';

class MbtilesLocalServer {
  HttpServer? _server;
  Database? _db;

  /// Inicia el servidor ligero en el puerto 8080 usando la base de datos SQlite local
  Future<void> startServer(String mbtilesPath) async {
    // 1. Abrir la BD en modo solo lectura para máxima eficiencia
    _db = await openDatabase(mbtilesPath, readOnly: true);
    
    // 2. Levantar el Interceptor Web Server en loopback
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 8080);
    print("🚀 MBTiles Local Server corriendo en http://localhost:8080");

    // 3. Escuchar las peticiones de mapa de MapLibre (ej. /tiles/14/5/7.pbf)
    _server!.listen((HttpRequest request) async {
      try {
        final uri = request.uri.path;
        final segments = uri.split('/');
        
        if (segments.length >= 4) {
          final z = int.parse(segments[segments.length - 3]);
          final x = int.parse(segments[segments.length - 2]);
          final yStr = segments[segments.length - 1].split('.').first;
          final y = int.parse(yStr);

          // ⚠️ Crucial: En MBTiles, el eje Y está invertido (TMS) respecto a XYZ (lo que usa MapLibre usualmente).
          final tmsY = (1 << z) - 1 - y;

          // Hacemos el SELECT a la BD siguiendo el estándar MBTiles
          final List<Map<String, dynamic>> result = await _db!.query(
            'tiles',
            columns: ['tile_data'],
            where: 'zoom_level = ? AND tile_column = ? AND tile_row = ?',
            whereArgs: [z, x, tmsY],
          );

          if (result.isNotEmpty && result.first['tile_data'] != null) {
            final tileData = result.first['tile_data'] as List<int>;
            
            // Retorna el Bloque de Binarios al mapa para renderizar
            request.response
              ..headers.contentType = ContentType('application', 'x-protobuf')
              ..headers.add('Access-Control-Allow-Origin', '*') // Necesario para Web/Cors
              ..headers.add('Cache-Control', 'max-age=31536000') // Optimización de Caching
              ..add(tileData);
          } else {
            // El tile no existe en la base offline
            request.response.statusCode = HttpStatus.notFound;
          }
        } else {
          request.response.statusCode = HttpStatus.badRequest;
        }
      } catch (e) {
        request.response.statusCode = HttpStatus.internalServerError;
      } finally {
        await request.response.close();
      }
    });
  }

  void stop() {
    _server?.close();
    _db?.close();
  }
}
