import 'package:sqflite_sqlcipher/sqflite.dart';
import 'package:path/path.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:convert';
import 'dart:math';

class SqlitePoiDatasource {
  Database? _db;
  final _secureStorage = const FlutterSecureStorage();

  Future<String> _getEncryptionKey() async {
    String? key = await _secureStorage.read(key: 'mazze_db_key');
    if (key == null) {
      // Generar llave AES-256 segura (32 bytes)
      final random = Random.secure();
      final values = List<int>.generate(32, (i) => random.nextInt(256));
      key = base64UrlEncode(values);
      await _secureStorage.write(key: 'mazze_db_key', value: key);
    }
    return key;
  }

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDB();
    return _db!;
  }

  Future<Database> _initDB() async {
    final dbPath = join(await getDatabasesPath(), 'mazze_pois_v3_secure.db');
    final dbPassword = await _getEncryptionKey();

    return await openDatabase(
      dbPath,
      password: dbPassword, // 🔒 Cifrado Fuerte Activado
      version: 1,
      onCreate: (db, version) async {
        // Tabla estándar compatible con todos los Android (sin FTS5)
        await db.execute('''
          CREATE TABLE poi_data (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            category TEXT NOT NULL,
            lat REAL NOT NULL,
            lng REAL NOT NULL
          )
        ''');

        // Índice en nombre para acelerar la búsqueda LIKE
        await db.execute('CREATE INDEX idx_poi_name ON poi_data(name)');

        // Insertar POIs de prueba local
        await _insertMockData(db);
      },
    );
  }

  Future<void> _insertMockData(Database db) async {
    final mockPois = [
      // 📍 Región de la Araucanía, Chile
      {'name': 'Plaza Aníbal Pinto Temuco', 'cat': 'Plaza', 'lat': -38.7397, 'lng': -72.5905},
      {'name': 'Portal Temuco Shopping', 'cat': 'Comercio', 'lat': -38.7399, 'lng': -72.6131},
      {'name': 'Hospital Hernán Henríquez Aravena', 'cat': 'Salud', 'lat': -38.7358, 'lng': -72.5843},
      {'name': 'Universidad de La Frontera (UFRO)', 'cat': 'Educación', 'lat': -38.7491, 'lng': -72.6167},
      {'name': 'Volcán Villarrica', 'cat': 'Atracción Natural', 'lat': -39.4200, 'lng': -71.9395},
      {'name': 'Casino Enjoy Pucón', 'cat': 'Entretenimiento', 'lat': -39.2778, 'lng': -71.9751},
      {'name': 'Gasolinera Copec Pedro de Valdivia', 'cat': 'Combustible', 'lat': -38.7410, 'lng': -72.6200},
      {'name': 'Parque Nacional Conguillío', 'cat': 'Parque Nacional', 'lat': -38.6433, 'lng': -71.6444},
      
      // 🌍 Ubicaciones Mundiales (Europa, Asia, Norte, Sur, África, Oceanía)
      {'name': 'Torre Eiffel', 'cat': 'Monumento', 'lat': 48.8584, 'lng': 2.2945},
      {'name': 'Plaza Mayor Madrid', 'cat': 'Plaza', 'lat': 40.4154, 'lng': -3.7074},
      {'name': 'Estatua de la Libertad', 'cat': 'Monumento', 'lat': 40.6892, 'lng': -74.0445},
      {'name': 'Tokyo Tower (東京タワー)', 'cat': 'Monumento', 'lat': 35.6586, 'lng': 139.7454},
      {'name': 'Sydney Opera House', 'cat': 'Cultura', 'lat': -33.8568, 'lng': 151.2153},
      {'name': 'Burj Khalifa Dubai', 'cat': 'Edificio', 'lat': 25.1972, 'lng': 55.2744},
      {'name': 'Machu Picchu', 'cat': 'Ruinas', 'lat': -13.1631, 'lng': -72.5450},
      {'name': 'Taj Mahal', 'cat': 'Monumento', 'lat': 27.1751, 'lng': 78.0421},
      {'name': 'Coliseo Romano', 'cat': 'Monumento', 'lat': 41.8902, 'lng': 12.4922},
      {'name': 'Montaña de la Mesa', 'cat': 'Atracción Natural', 'lat': -33.9573, 'lng': 18.4031}, // Cape Town
      {'name': 'Copacabana', 'cat': 'Playa', 'lat': -22.9711, 'lng': -43.1822},
      {'name': 'Chichén Itzá', 'cat': 'Ruinas', 'lat': 20.6843, 'lng': -88.5678},
    ];

    for (var p in mockPois) {
      await db.insert('poi_data', {
        'name': p['name'],
        'category': p['cat'],
        'lat': p['lat'],
        'lng': p['lng'],
      });
    }
  }

  Future<List<Map<String, dynamic>>> searchByName(String query) async {
    final db = await database;
    // Búsqueda por LIKE: compatible con todos los Android
    return await db.rawQuery(
      "SELECT id, name, category, lat, lng FROM poi_data WHERE name LIKE ? LIMIT 10",
      ['%$query%'],
    );
  }
}
