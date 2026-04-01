import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:safe_device/safe_device.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'core/di/injection.dart' as di;
import 'presentation/map/pages/offline_map_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Jailbreak / Root Detection (Security Hardening)
  if (!kIsWeb) {
    bool jailbroken = false;
    try {
      jailbroken = await SafeDevice.isJailBroken;
    } catch (_) {}
    
    if (jailbroken) {
      print("CRITICAL: Dispositivo comprometido (Root/Jailbreak). Abortando ejecución.");
      SystemNavigator.pop();
      exit(0);
    }
  }

  // 2. Inicializar FFI para Desktop (Windows/Linux/macOS)
  if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  await di.initDependencies();
  runApp(const MazzeApp());
}

class MazzeApp extends StatelessWidget {
  const MazzeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mazze Offline Nav',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: const OfflineMapPage(),
      debugShowCheckedModeBanner: false,
    );
  }
}
