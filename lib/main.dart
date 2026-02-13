import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:period_tracking/models/cycle_log.dart';
import 'package:period_tracking/models/symptom.dart';
import 'package:period_tracking/models/user_health_profile.dart';
import 'package:period_tracking/screens/auth_gate.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:period_tracking/firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _initServices();
  runApp(const MyApp());
}

Future<void> _initServices() async {
  // Load .env: try root asset first, then assets/.env (for release builds where only assets are bundled)
  bool loaded = false;
  try {
    await dotenv.load(fileName: ".env");
    loaded = true;
  } catch (e) {
    try {
      await dotenv.load(fileName: "assets/.env");
      loaded = true;
    } catch (_) {}
  }
  if (!loaded) {
    print('WARNING: Could not load .env from ".env" or "assets/.env". Add one of these with GEMINI_API_KEY for the AI assistant.');
  }
  final raw = dotenv.env['GEMINI_API_KEY']?.trim() ?? '';
  final keys = raw.split(',').map((s) => s.trim().replaceFirst(RegExp(r'\.$'), '')).where((s) => s.isNotEmpty).toList();
  if (keys.isEmpty) {
    print('CRITICAL: GEMINI_API_KEY is not set in .env. AI assistant will not work. Add key(s) and restart. Get a free key at aistudio.google.com');
  } else {
    print('GEMINI_API_KEY loaded: ${keys.length} key(s) for AI assistant.');
    if (keys.first.length >= 5) {
      print('DEBUG: First 5 chars of API Key: ${keys.first.substring(0, 5)}...');
    }
  }

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await _initHive();
}

Future<void> _initHive() async {
  await Hive.initFlutter();
  const secureStorage = FlutterSecureStorage();
  final encryptionKeyString = await secureStorage.read(key: 'key');
  late final List<int> encryptionKey;
  if (encryptionKeyString == null) {
    final key = Hive.generateSecureKey();
    await secureStorage.write(key: 'key', value: base64UrlEncode(key));
    encryptionKey = key;
  } else {
    encryptionKey = base64Url.decode(encryptionKeyString);
  }

  if (!Hive.isAdapterRegistered(1)) Hive.registerAdapter(CycleLogAdapter());
  if (!Hive.isAdapterRegistered(6)) Hive.registerAdapter(FlowIntensityAdapter());
  if (!Hive.isAdapterRegistered(2)) Hive.registerAdapter(SymptomAdapter());
  if (!Hive.isAdapterRegistered(5)) Hive.registerAdapter(SymptomIntensityAdapter());
  if (!Hive.isAdapterRegistered(3)) Hive.registerAdapter(UserHealthProfileAdapter());
  if (!Hive.isAdapterRegistered(4)) Hive.registerAdapter(CycleTypeAdapter());

  final cipher = HiveAesCipher(encryptionKey);

  // Open encrypted boxes with recovery: if key was lost or data corrupted, start fresh
  await _openEncryptedBox('cycle_history_box', cipher);
  await _openEncryptedBox('symptom_log_box', cipher);
  await _openEncryptedBox('user_profile_box', cipher);
  await _openEncryptedLazyBox('ai_conversation_box', cipher);

  await Hive.openBox('app_settings_box');
}

/// Opens an encrypted box; on decryption/corruption error, deletes the box and opens a new one.
Future<void> _openEncryptedBox(String name, HiveAesCipher cipher) async {
  try {
    await Hive.openBox(name, encryptionCipher: cipher);
  } catch (e) {
    try {
      await Hive.deleteBoxFromDisk(name);
    } catch (_) {}
    await Hive.openBox(name, encryptionCipher: cipher);
  }
}

Future<void> _openEncryptedLazyBox(String name, HiveAesCipher cipher) async {
  try {
    await Hive.openLazyBox(name, encryptionCipher: cipher);
  } catch (e) {
    try {
      await Hive.deleteBoxFromDisk(name);
    } catch (_) {}
    await Hive.openLazyBox(name, encryptionCipher: cipher);
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Swan',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFa01c3f)),
        useMaterial3: true,
      ),
      home: const AuthGate(),
      debugShowCheckedModeBanner: false,
    );
  }
}
