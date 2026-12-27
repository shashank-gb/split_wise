import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:split_wise/models/app_config.dart';

/*
  RECOMMENDED FIRESTORE SECURITY RULES FOR `settings/app_config`:
  
  rules_version = '2';
  service cloud.firestore {
    match /databases/{database}/documents {
      match /settings/app_config {
        // Allow all users (authenticated or anonymous) to read app configuration
        allow read: if true;
        
        // Disallow client writes so only developers/admins can edit from Firebase Console
        allow write: if false;
      }
    }
  }
*/

class AppConfigService {
  static final AppConfigService instance = AppConfigService._();
  AppConfigService._();

  static const String _prefKeyConfigJson = 'app_config_cached_json';
  static const String _prefKeyLastFetchMs = 'app_config_last_fetch_ms';
  static const int _cacheDurationMs = 24 * 60 * 60 * 1000; // 24 hours in ms

  AppConfig _currentConfig = const AppConfig();
  AppConfig get currentConfig => _currentConfig;

  Future<void> loadConfig({bool forceRefresh = false}) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // 1. Instantly load cached JSON from SharedPreferences for zero-blocking startup
      final cachedJson = prefs.getString(_prefKeyConfigJson);
      if (cachedJson != null && cachedJson.isNotEmpty) {
        _currentConfig = AppConfig.fromJson(cachedJson);
        debugPrint('ConfigDebug: Loaded cached AppConfig from SharedPreferences.');
      } else {
        _currentConfig = const AppConfig();
        debugPrint('ConfigDebug: Using default AppConfig.');
      }

      final lastFetchMs = prefs.getInt(_prefKeyLastFetchMs) ?? 0;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final isExpired = (nowMs - lastFetchMs) > _cacheDurationMs;

      // 2. Fetch from Firestore if forceRefresh is true or cache is older than 24h
      if (forceRefresh || isExpired) {
        debugPrint('ConfigDebug: Fetching fresh AppConfig from Firestore (force=$forceRefresh, expired=$isExpired)...');
        final docSnap = await FirebaseFirestore.instance.collection('settings').doc('app_config').get();

        if (docSnap.exists && docSnap.data() != null) {
          final freshConfig = AppConfig.fromMap(docSnap.data());
          _currentConfig = freshConfig;

          await prefs.setString(_prefKeyConfigJson, freshConfig.toJson());
          await prefs.setInt(_prefKeyLastFetchMs, nowMs);
          debugPrint('ConfigDebug: Successfully refreshed and cached AppConfig from Firestore.');
        } else {
          debugPrint('ConfigDebug: Firestore app_config document does not exist yet. Retaining current config.');
        }
      } else {
        debugPrint('ConfigDebug: AppConfig cache is fresh (${(nowMs - lastFetchMs) ~/ (1000 * 60)} mins old). Skipping network fetch.');
      }
    } catch (e) {
      debugPrint('ConfigDebug: Error loading AppConfig (silent fallback to cached/defaults): $e');
    }
  }
}
