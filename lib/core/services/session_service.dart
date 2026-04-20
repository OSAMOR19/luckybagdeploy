import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/session_config.dart';

class SessionService {
  static const String _sessionKey = 'user_session';
  static const String _loginTimeKey = 'login_time';
  static const String _sessionDurationKey = 'session_duration';

  // Default session duration: 30 minutes
  static const int _defaultSessionDurationMinutes =
      SessionConfig.defaultSessionDurationMinutes;

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  // Get session duration in minutes (configurable)
  Future<int> getSessionDuration() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final duration = prefs.getInt(_sessionDurationKey);
      return duration ?? _defaultSessionDurationMinutes;
    } catch (e) {
      return _defaultSessionDurationMinutes;
    }
  }

  // Set session duration in minutes
  Future<void> setSessionDuration(int minutes) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_sessionDurationKey, minutes);
    } catch (e) {
      // Fallback to shared preferences if secure storage fails
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_sessionDurationKey, minutes);
    }
  }

  // Save user session with login time
  Future<void> saveSession(String token, Map<String, dynamic> userData) async {
    try {
      final sessionData = {
        'token': token,
        'userData': userData,
        'loginTime': DateTime.now().millisecondsSinceEpoch,
      };

      // Store sensitive data in secure storage
      await _secureStorage.write(
          key: _sessionKey, value: jsonEncode(sessionData));

      // Store non-sensitive data in shared preferences for quick access
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', token);
      await prefs.setString('user_id', userData['id']?.toString() ?? '');
      await prefs.setString(
          'user_name', userData['fullname'] ?? userData['name'] ?? '');
      await prefs.setString('user_email', userData['email'] ?? '');
      await prefs.setString('user_phone', userData['phone_number'] ?? '');
      await prefs.setBool('user_verified', userData['is_verified'] ?? false);
      await prefs.setInt(_loginTimeKey, DateTime.now().millisecondsSinceEpoch);
    } catch (e) {
      // Fallback to shared preferences if secure storage fails
      await _saveToSharedPreferences(token, userData);
    }
  }

  // Save to shared preferences as fallback
  Future<void> _saveToSharedPreferences(
      String token, Map<String, dynamic> userData) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
    await prefs.setString('user_id', userData['id']?.toString() ?? '');
    await prefs.setString(
        'user_name', userData['fullname'] ?? userData['name'] ?? '');
    await prefs.setString('user_email', userData['email'] ?? '');
    await prefs.setString('user_phone', userData['phone_number'] ?? '');
    await prefs.setBool('user_verified', userData['is_verified'] ?? false);
    await prefs.setInt(_loginTimeKey, DateTime.now().millisecondsSinceEpoch);
  }

  // Check if session is valid
  Future<bool> isSessionValid() async {
    try {
      // First try to get from secure storage
      final sessionData = await _secureStorage.read(key: _sessionKey);
      if (sessionData != null) {
        final session = jsonDecode(sessionData);
        return _isSessionTimeValid(session['loginTime']);
      }

      // Fallback to shared preferences
      final prefs = await SharedPreferences.getInstance();
      final loginTime = prefs.getInt(_loginTimeKey);
      if (loginTime != null) {
        return _isSessionTimeValid(loginTime);
      }

      return false;
    } catch (e) {
      // Fallback to shared preferences
      final prefs = await SharedPreferences.getInstance();
      final loginTime = prefs.getInt(_loginTimeKey);
      if (loginTime != null) {
        return _isSessionTimeValid(loginTime);
      }
      return false;
    }
  }

  // Check if session time is within the allowed duration
  bool _isSessionTimeValid(int loginTime) {
    // We'll get the session duration from shared preferences
    // For now, use default duration
    final sessionDuration = _defaultSessionDurationMinutes;
    final currentTime = DateTime.now().millisecondsSinceEpoch;
    final sessionDurationMs =
        sessionDuration * 60 * 1000; // Convert minutes to milliseconds

    return (currentTime - loginTime) < sessionDurationMs;
  }

  // Get stored session data
  Future<Map<String, dynamic>?> getSessionData() async {
    try {
      // Try secure storage first
      final sessionData = await _secureStorage.read(key: _sessionKey);
      if (sessionData != null) {
        return jsonDecode(sessionData);
      }

      // Fallback to shared preferences
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      final loginTime = prefs.getInt(_loginTimeKey);

      if (token != null && loginTime != null) {
        return {
          'token': token,
          'userData': {
            'id': prefs.getString('user_id'),
            'fullname': prefs.getString('user_name'),
            'email': prefs.getString('user_email'),
            'phone_number': prefs.getString('user_phone'),
            'is_verified': prefs.getBool('user_verified') ?? false,
          },
          'loginTime': loginTime,
        };
      }

      return null;
    } catch (e) {
      // Fallback to shared preferences
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      final loginTime = prefs.getInt(_loginTimeKey);

      if (token != null && loginTime != null) {
        return {
          'token': token,
          'userData': {
            'id': prefs.getString('user_id'),
            'fullname': prefs.getString('user_name'),
            'email': prefs.getString('user_email'),
            'phone_number': prefs.getString('user_phone'),
            'is_verified': prefs.getBool('user_verified') ?? false,
          },
          'loginTime': loginTime,
        };
      }
      return null;
    }
  }

  // Clear session data
  Future<void> clearSession() async {
    try {
      await _secureStorage.delete(key: _sessionKey);
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_loginTimeKey);
      await prefs.remove('auth_token');
      await prefs.remove('user_id');
      await prefs.remove('user_name');
      await prefs.remove('user_email');
      await prefs.remove('user_phone');
      await prefs.remove('user_verified');
    } catch (e) {
      // Clear shared preferences as fallback
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_loginTimeKey);
      await prefs.remove('auth_token');
      await prefs.remove('user_id');
      await prefs.remove('user_name');
      await prefs.remove('user_email');
      await prefs.remove('user_phone');
      await prefs.remove('user_verified');
    }
  }

  // Get remaining session time in minutes
  Future<int> getRemainingSessionTime() async {
    try {
      final sessionData = await getSessionData();
      if (sessionData == null) return 0;

      final loginTime = sessionData['loginTime'];
      final sessionDuration = await getSessionDuration();
      final currentTime = DateTime.now().millisecondsSinceEpoch;
      final sessionDurationMs = sessionDuration * 60 * 1000;
      final elapsedTime = currentTime - loginTime;
      final remainingTime = sessionDurationMs - elapsedTime;

      return remainingTime > 0 ? (remainingTime / (60 * 1000)).round() : 0;
    } catch (e) {
      return 0;
    }
  }

  // Extend session (useful for keeping user logged in during active use)
  Future<void> extendSession() async {
    try {
      final sessionData = await getSessionData();
      if (sessionData != null) {
        final updatedSessionData = {
          ...sessionData,
          'loginTime': DateTime.now().millisecondsSinceEpoch,
        };

        await _secureStorage.write(
            key: _sessionKey, value: jsonEncode(updatedSessionData));
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt(
            _loginTimeKey, DateTime.now().millisecondsSinceEpoch);
      }
    } catch (e) {
      // Fallback to shared preferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_loginTimeKey, DateTime.now().millisecondsSinceEpoch);
    }
  }
}
