import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../config/app_config.dart';

class StorageService {
  static const _kAccessToken = 'se_mobile_access_token';
  static const _kBaseUrl = 'se_mobile_base_url';
  static const _kThemeMode = 'se_mobile_theme_mode';
  static const _kDeviceId = 'se_mobile_device_id';

  final FlutterSecureStorage _secure = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  Future<String?> getAccessToken() => _secure.read(key: _kAccessToken);

  Future<void> saveAccessToken(String token) =>
      _secure.write(key: _kAccessToken, value: token);

  Future<void> clearAccessToken() => _secure.delete(key: _kAccessToken);

  Future<String> getDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString(_kDeviceId);
    if (id == null || id.isEmpty) {
      id = 'mobile-${const Uuid().v4()}';
      await prefs.setString(_kDeviceId, id);
    }
    return id;
  }

  Future<String> getBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_kBaseUrl);
    if (saved == null || saved.trim().isEmpty) return AppConfig.defaultBaseUrl;
    return saved.trim().replaceAll(RegExp(r'/+$'), '');
  }

  Future<void> saveBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    final normalized = url.trim().replaceAll(RegExp(r'/+$'), '');
    await prefs.setString(
      _kBaseUrl,
      normalized.isEmpty ? AppConfig.defaultBaseUrl : normalized,
    );
  }

  Future<ThemeMode> getThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kThemeMode) ?? 'system';
    switch (raw) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = mode == ThemeMode.light
        ? 'light'
        : mode == ThemeMode.dark
            ? 'dark'
            : 'system';
    await prefs.setString(_kThemeMode, raw);
  }
}
