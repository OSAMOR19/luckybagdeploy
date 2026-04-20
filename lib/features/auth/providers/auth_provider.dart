import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/cache_service.dart';
import '../../../core/services/session_service.dart';

class AuthProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  final CacheService _cacheService = CacheService();
  final SessionService _sessionService = SessionService();
  bool _isLoggedIn = false;
  bool _isAuthenticated = false; // Add this line
  String? _token;
  String? _userId;
  String? _name;
  String? _email;
  String? _phoneNumber;
  bool _isVerified = false;

  // Getters
  bool get isLoggedIn => _isLoggedIn;
  bool get isAuthenticated => _isAuthenticated; // Add this getter
  String? get token => _token;
  String? get userId => _userId;
  String? get name => _name;
  String? get email => _email;
  String? get phoneNumber => _phoneNumber;
  bool get isVerified => _isVerified;

  // Initialize auth state from session service
  Future<void> initAuthState() async {
    try {
      // Check if session is valid
      final isSessionValid = await _sessionService.isSessionValid();

      if (isSessionValid) {
        // Get session data
        final sessionData = await _sessionService.getSessionData();

        if (sessionData != null) {
          _token = sessionData['token'];
          _apiService.setAuthToken(_token!);

          final userData = sessionData['userData'];
          _userId = userData['id']?.toString();
          _name = userData['fullname'];
          _email = userData['email'];
          _phoneNumber = userData['phone_number'];
          _isVerified = userData['is_verified'] ?? false;

          _isLoggedIn = true;
          _isAuthenticated = true;

          if (kDebugMode) {
            print('Session restored successfully. User: $_name');
          }
        }
      } else {
        // Session expired, clear any stale data
        if (kDebugMode) {
          print('Session expired, clearing stale data');
        }
        await _clearStaleData();
      }

      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('Error initializing auth state: $e');
      }
      // Clear any stale data on error
      await _clearStaleData();
      notifyListeners();
    }
  }

  // Clear stale data when session is invalid
  Future<void> _clearStaleData() async {
    _token = null;
    _userId = null;
    _name = null;
    _email = null;
    _phoneNumber = null;
    _isVerified = false;
    _isLoggedIn = false;
    _isAuthenticated = false;

    // Clear API service token
    _apiService.clearAuthToken();

    // Clear session service
    await _sessionService.clearSession();
  }

  // Save auth data using session service
  Future<void> _saveAuthData() async {
    if (_token != null && _userId != null) {
      final userData = {
        'id': _userId,
        'fullname': _name,
        'email': _email,
        'phone_number': _phoneNumber,
        'is_verified': _isVerified,
      };

      await _sessionService.saveSession(_token!, userData);
    }
  }

  // Register a new user
  Future<void> register(String fullname, String email, String phoneNumber,
      String password) async {
    try {
      final response =
          await _apiService.register(fullname, email, phoneNumber, password);

      if (response['data'] != null) {
        final userData = response['data'];

        if (userData['token'] != null) {
          _token = userData['token'];
        }

        if (userData['newuser'] != null) {
          final user = userData['newuser'];
          _userId = user['id']?.toString();
          _name = user['fullname'];
          _email = user['email'];
          _phoneNumber = user['phone_number'];
          _isVerified = user['is_verified'] ?? false;
        }

        _isLoggedIn = true;
        await _saveAuthData();
        notifyListeners();
      }
    } catch (e) {
      rethrow;
    }
  }

  // Request SMS OTP
  // Request SMS OTP
  Future<void> requestSmsOtp(String phoneNumber) async {
    try {
      final response = await _apiService.requestSmsOtp(phoneNumber);
      if (kDebugMode) {
        print('SMS OTP Response: $response');
      }
    } catch (e) {
      if (kDebugMode) {
        print('SMS OTP Request Error: $e');
      }
      rethrow;
    }
  }

  // Request Email Verification
  Future<void> requestEmailVerification(String email) async {
    try {
      await _apiService.requestEmailVerification(email);
    } catch (e) {
      rethrow;
    }
  }

  // Verify OTP
  // Verify OTP
  Future<void> verifyOtp(String identifier, String code,
      {String method = 'phone'}) async {
    if (code.isEmpty) {
      throw Exception('OTP code is required');
    }

    if (identifier.isEmpty) {
      throw Exception(
          method == 'phone' ? 'Phone number is required' : 'Email is required');
    }

    try {
      if (kDebugMode) {
        print(
            'AuthProvider: Verifying OTP $code for ${method == "phone" ? "phone" : "email"} $identifier');
      }

      final response =
          await _apiService.verifyOtp(identifier, code, method: method);

      if (kDebugMode) {
        print('AuthProvider: Full response: $response');
      }

      // More flexible success check
      bool isSuccess = false;
      if (response['status'] == 'success' || response['success'] == true) {
        isSuccess = true;
      } else if (response['data'] != null) {
        // Some APIs just return data on success without a status field
        isSuccess = true;
      }

      if (isSuccess) {
        if (kDebugMode) {
          print('AuthProvider: OTP verification successful');
        }

        // Update user verification status
        _isVerified = true;

        // If token is provided in the response, update it
        if (response['data'] != null && response['data']['token'] != null) {
          _token = response['data']['token'];
          _apiService.setAuthToken(
              _token!); // Make sure to set the token in the API service
          if (kDebugMode) {
            print('AuthProvider: Token updated: $_token');
          }
        } else {
          if (kDebugMode) {
            print('AuthProvider: No token in response data');
          }
        }

        // Update authentication state
        _isAuthenticated = true;
        _isLoggedIn = true;

        // Save auth data to shared preferences
        await _saveAuthData();
        notifyListeners();
      } else {
        if (kDebugMode) {
          print(
              'AuthProvider: Verification failed - response does not indicate success');
        }
        throw Exception('Verification failed');
      }
    } catch (e) {
      if (kDebugMode) {
        print('AuthProvider: verifyOtp error: $e');
      }
      rethrow;
    }
  }

  // Remove the separate verifyEmailOtp method and use the unified verifyOtp method instead
  Future<void> verifyEmailOtp(String email, String code) async {
    if (code.isEmpty) {
      throw Exception('OTP code is required');
    }

    if (email.isEmpty) {
      throw Exception('Email is required');
    }

    try {
      // Use the verifyEmailOtp method from ApiService
      final response = await _apiService.verifyEmailOtp(email, code);

      if (response['status'] == 'success' || response['success'] == true) {
        // Update user verification status
        _isVerified = true;

        // If token is provided in the response, update it
        if (response['data'] != null && response['data']['token'] != null) {
          _token = response['data']['token'];
          _apiService.setAuthToken(_token!);
        }

        // Update user data if available
        if (response['data'] != null && response['data']['user'] != null) {
          final userData = response['data']['user'];
          _userId = userData['id']?.toString();
          _name = userData['fullname'] ?? userData['name'];
          _email = userData['email'] ?? email;
          _phoneNumber = userData['phone_number'];
        }

        // Save updated auth data
        _isLoggedIn = true;
        await _saveAuthData();
        notifyListeners();
      } else {
        throw Exception(response['message'] ?? 'Failed to verify Email OTP');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Verify Email OTP error: $e');
      }
      throw e;
    }
  }

  // Login with phone number and password
  // In the login method
  Future<void> login(String phoneNumber, String password) async {
    try {
      if (kDebugMode) {
        print('Attempting login with phone: $phoneNumber');
        print('Password length: ${password.length}');
      }

      final response = await _apiService.login(phoneNumber, password);

      if (kDebugMode) {
        print('Login response: $response');
      }

      if (response['status'] == 'success' ||
          response['success'] == true ||
          response['data'] != null) {
        // Update user data if available
        if (response['data'] != null) {
          if (response['data']['token'] != null) {
            _token = response['data']['token'];
            _apiService.setAuthToken(_token!);
          }

          if (response['data']['user'] != null) {
            final userData = response['data']['user'];
            _userId = userData['id']?.toString();
            _name = userData['fullname'] ?? userData['name'];
            _email = userData['email'];
            _phoneNumber = userData['phone_number'] ?? phoneNumber;
            _isVerified = userData['is_verified'] ?? false;
          }
        }

        _isLoggedIn = true;
        _isAuthenticated = true;
        await _saveAuthData();
        notifyListeners();
      } else {
        throw Exception(response['message'] ?? 'Login failed');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Login error: $e');
      }
      rethrow;
    }
  }

  // Logout method
  Future<void> logout() async {
    try {
      // Clear all cache when logging out
      _cacheService.clearAllCache();

      // Clear auth token from API service
      _apiService.clearAuthToken();

      // Clear local state
      _token = null;
      _userId = null;
      _name = null;
      _email = null;
      _phoneNumber = null;
      _isVerified = false;
      _isLoggedIn = false;
      _isAuthenticated = false;

      // Clear session data
      await _sessionService.clearSession();

      notifyListeners();

      if (kDebugMode) {
        print('User logged out successfully. All cache and session cleared.');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Logout error: $e');
      }
      // Even if there's an error, clear the local state
      _token = null;
      _userId = null;
      _name = null;
      _email = null;
      _phoneNumber = null;
      _isVerified = false;
      _isLoggedIn = false;
      _isAuthenticated = false;
      notifyListeners();
    }
  }

  // Extend session (useful for keeping user logged in during active use)
  Future<void> extendSession() async {
    try {
      await _sessionService.extendSession();
      if (kDebugMode) {
        print('Session extended successfully');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error extending session: $e');
      }
    }
  }

  // Check if session is about to expire (within 5 minutes)
  Future<bool> isSessionAboutToExpire() async {
    try {
      final remainingTime = await _sessionService.getRemainingSessionTime();
      return remainingTime <= 5; // 5 minutes or less
    } catch (e) {
      return false;
    }
  }

  // Get remaining session time in minutes
  Future<int> getRemainingSessionTime() async {
    try {
      return await _sessionService.getRemainingSessionTime();
    } catch (e) {
      return 0;
    }
  }
}
