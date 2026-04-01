import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

import '../../domain/repositories/map_repository.dart';
import '../datasources/mbtiles_local_server.dart';

class MapRepositoryImpl implements IMapRepository {
  final MbtilesLocalServer _tileServer = MbtilesLocalServer();
  bool _isServerRunning = false;

  Future<String> _copyMbtilesToAppDir(String assetPath, String dbName) async {
    final dbPath = join(await getDatabasesPath(), dbName);
    final file = File(dbPath);
    if (await file.exists()) return dbPath; // Ya cacheado offline.

    try {
      print("Intentando extraer .mbtiles desde Assets al almacenamiento físico...");
      ByteData data = await rootBundle.load(assetPath);
      List<int> bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      await file.writeAsBytes(bytes, flush: true);
      print("¡Datos Offline inyectados exitosamente!");
    } catch (e) {
      print("⚠️ No se encontró en Assets. Tolerancia a Fallos activada: generando base SQLite vacía.");
      final db = await openDatabase(dbPath, version: 1, onCreate: (db, version) async {
        await db.execute('CREATE TABLE tiles (zoom_level integer, tile_column integer, tile_row integer, tile_data blob)');
      });
      await db.close();
    }
    return dbPath;
  }

  @override
  Future<String> getOfflineStylePath() async {
    // Para todas las plataformas: usar el estilo de calles oscuras de CARTO (Waze-like)
    // Este estilo es gratuito, no requiere API key y muestra calles reales con detalle HD.
    return 'https://basemaps.cartocdn.com/gl/dark-matter-gl-style/style.json';
  }
}
