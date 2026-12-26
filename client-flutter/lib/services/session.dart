import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';

class Session {
  static const String _tokenKey = 'token';
  static const String _userKey = 'user';
  static const String _baseUrlKey = 'base_url';

  static String? _token;
  static AppUser? user;
  static String baseUrl = defaultBaseUrl;
  static bool sessionExpired = false;
  static final ValueNotifier<int> unauthorizedTick = ValueNotifier<int>(0);

  static String get defaultBaseUrl =>
      kIsWeb ? Uri.base.origin : 'http://10.0.2.2:3000';

  static String? get token => _token;

  static bool get isLoggedIn => _token != null && user != null;

  static bool _isExpiredToken(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return true;
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      if (payload is Map && payload['exp'] is int) {
        final expMs = (payload['exp'] as int) * 1000;
        return expMs <= DateTime.now().millisecondsSinceEpoch;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    baseUrl = prefs.getString(_baseUrlKey) ?? defaultBaseUrl;
    _token = prefs.getString(_tokenKey);
    if (_token != null && _isExpiredToken(_token!)) {
      _token = null;
      sessionExpired = true;
      await prefs.remove(_tokenKey);
      await prefs.remove(_userKey);
    }
    final rawUser = prefs.getString(_userKey);
    if (rawUser != null && rawUser.isNotEmpty) {
      try {
        user = AppUser.fromJson(jsonDecode(rawUser) as Map<String, dynamic>);
      } catch (_) {
        user = null;
      }
    }
  }

  static Future<void> saveLogin(String token, AppUser appUser) async {
    _token = token;
    user = appUser;
    sessionExpired = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setString(_userKey, jsonEncode(appUser.toJson()));
  }

  static Future<void> saveUser(AppUser appUser) async {
    user = appUser;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(appUser.toJson()));
  }

  static Future<void> setBaseUrl(String value) async {
    var url = value.trim();
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    baseUrl = url;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_baseUrlKey, url);
  }

  static Future<void> logout() async {
    _token = null;
    user = null;
    sessionExpired = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
  }

  /// Ghép đường dẫn tương đối (ví dụ `/tai-lieu/...`) với địa chỉ máy chủ API.
  static String resolveUrl(String? path) {
    final raw = (path ?? '').trim();
    if (raw.isEmpty) return '';
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    final base = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    return raw.startsWith('/') ? '$base$raw' : '$base/$raw';
  }

  static Future<void> expireSession() async {
    if (_token == null && user == null) return;
    await logout();
    sessionExpired = true;
    unauthorizedTick.value++;
  }
}
