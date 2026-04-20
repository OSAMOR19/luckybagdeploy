import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_profile.dart';
import '../models/game.dart';
import '../models/winner.dart';
import '../models/ticket.dart';
import '../models/transaction.dart';
import '../models/transaction_simple.dart';

class ApiService {
  // Singleton pattern - ensure only one instance exists
  static final ApiService _instance = ApiService._internal();
  
  factory ApiService() {
    return _instance;
  }
  
  ApiService._internal();
  
  // Base URL from your Postman collection
  final String baseUrl = 'https://rubbyprospect.billyronks.xyz/api';

  // Network error handling utility
  String _handleNetworkError(dynamic error) {
    if (kDebugMode) {
      print('Network error details: $error');
    }

    // Handle different types of network errors
    if (error is SocketException) {
      return 'No internet connection. Please check your network and try again.';
    } else if (error is HttpException) {
      return 'Network error. Please check your connection and try again.';
    } else if (error is TimeoutException ||
        error.toString().toLowerCase().contains('timeout')) {
      return 'Connection timeout. Please check your internet connection and try again.';
    } else if (error.toString().toLowerCase().contains('web socket') ||
        error.toString().toLowerCase().contains('websocket')) {
      return 'Poor internet connection. Please check your network and try again.';
    } else if (error.toString().toLowerCase().contains('dns') ||
        error.toString().toLowerCase().contains('failed host lookup') ||
        error.toString().toLowerCase().contains('connection refused') ||
        error.toString().toLowerCase().contains('connection reset')) {
      return 'Unable to connect to server. Please check your internet connection.';
    } else {
      return 'Network error. Please check your connection and try again.';
    }
  }

  // Predicate: decide if error is likely network-related
  bool _isLikelyNetworkError(dynamic error) {
    if (error is SocketException ||
        error is HttpException ||
        error is TimeoutException) {
      return true;
    }
    if (error is http.ClientException) {
      return true;
    }
    final msg = error.toString().toLowerCase();
    // Conservative string checks to avoid false positives
    return msg.contains('websocket') ||
        msg.contains('web socket') ||
        msg.contains('dns') ||
        msg.contains('failed host lookup') ||
        msg.contains('connection refused') ||
        msg.contains('connection reset') ||
        msg.contains('software caused connection abort') ||
        msg.contains('timed out');
  }

  // Store the auth token
  String? _authToken;

  // Store the verification token
  String? _verificationToken;
  
  // Store contact info for password reset (email or phone)
  String? _resetContactInfo;
  bool? _resetIsEmail;

  // Getter for the auth token
  String? get authToken => _authToken;

  // Set auth token
  void setAuthToken(String token) {
    _authToken = token;
  }

  // Clear auth token (for logout)
  void clearAuthToken() {
    _authToken = null;
  }

  // Clear verification token and reset contact info
  void clearVerificationToken() {
    _verificationToken = null;
    _resetContactInfo = null;
    _resetIsEmail = null;
    _clearResetContactInfo(); // Also clear from SharedPreferences
    if (kDebugMode) {
      print('Cleared verification token and reset contact info');
    }
  }

  // Headers for authenticated requests
  Map<String, String> get _headers {
    final headers = {
      'Content-Type': 'application/json',
    };

    if (_authToken != null && _authToken!.isNotEmpty) {
      // Ensure token starts with "Bearer " if it doesn't already
      String authHeader = _authToken!;
      if (!authHeader.startsWith('Bearer ')) {
        authHeader = 'Bearer $_authToken';
      }
      headers['Authorization'] = authHeader;

      if (kDebugMode) {
        print('Auth header set: $authHeader');
      }
    } else {
      if (kDebugMode) {
        print('No auth token available for headers');
      }
    }

    return headers;
  }

  // Register a new user
  Future<Map<String, dynamic>> register(String fullname, String email,
      String phoneNumber, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/register'),
        headers: _headers,
        body: jsonEncode({
          'fullname': fullname,
          'email': email,
          'phone_number': phoneNumber,
          'password': password,
          'confirm_password':
              password, // Add this line to include confirm_password
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 201) {
        // If registration returns a token, store it
        if (data['data'] != null && data['data']['token'] != null) {
          setAuthToken(data['data']['token']);
        }
        return data;
      } else {
        throw Exception(data['message'] ?? 'Registration failed');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Registration error: $e');
      }
      if (_isLikelyNetworkError(e)) {
        throw Exception(_handleNetworkError(e));
      }
      rethrow;
    }
  }

  // Request SMS OTP verification
  Future<Map<String, dynamic>> requestSmsOtp(String phoneNumber) async {
    try {
      if (kDebugMode) {
        print('Requesting SMS OTP for phone number: $phoneNumber');
      }

      final uri = Uri.parse(
          '$baseUrl/auth/request-sms-otp-verification?phone_number=$phoneNumber');

      if (kDebugMode) {
        print('Request URI: $uri');
        print('Headers: $_headers');
      }

      final response = await http.get(
        uri,
        headers: _headers,
      );

      if (kDebugMode) {
        print('SMS OTP response status: ${response.statusCode}');
        print('SMS OTP response body: ${response.body}');
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        // Store the verification token if it's in the response
        if (data['data'] != null && data['data']['token'] != null) {
          // Store this token temporarily for verification purposes
          _verificationToken = data['data']['token'];
          if (kDebugMode) {
            print(
                'Received verification token: ${_verificationToken!.substring(0, 20)}...');
          }
          return data;
        }
        return data;
      } else {
        throw Exception(data['message'] ?? 'Failed to send OTP');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Request SMS OTP error: $e');
      }
      if (_isLikelyNetworkError(e)) {
        throw Exception(_handleNetworkError(e));
      }
      rethrow;
    }
  }

  // Request Email verification
  Future<Map<String, dynamic>> requestEmailVerification(String email) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/auth/request-email-verification?email=$email'),
        headers: _headers,
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return data;
      } else {
        throw Exception(data['message'] ?? 'Failed to send email verification');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Request email verification error: $e');
      }
      if (_isLikelyNetworkError(e)) {
        throw Exception(_handleNetworkError(e));
      }
      rethrow;
    }
  }

  // Verify OTP - UPDATED WITH ENHANCED ERROR HANDLING
  Future<Map<String, dynamic>> verifyOtp(String identifier, String otp,
      {String method = 'phone'}) async {
    try {
      // Ensure OTP is properly formatted
      final cleanOtp = otp.trim().replaceAll(RegExp(r'\s+'), '');

      if (kDebugMode) {
        print('Sending OTP verification request with identifier: $identifier');
        print('Method: $method');
        print('Original OTP: "$otp"');
        print('Cleaned OTP: "$cleanOtp"');
        print('OTP length: ${cleanOtp.length}');
        print(
            'Using verification token: ${_verificationToken != null ? "Yes" : "No"}');
      }

      // Enhanced OTP validation
      if (cleanOtp.isEmpty) {
        throw Exception('OTP code is required');
      }

      if (cleanOtp.length != 4) {
        throw Exception('OTP must be exactly 4 digits');
      }

      if (!RegExp(r'^\d{4}$').hasMatch(cleanOtp)) {
        throw Exception('OTP must contain only numbers');
      }

      // Validate identifier
      if (identifier.trim().isEmpty) {
        throw Exception(method == 'phone'
            ? 'Phone number is required'
            : 'Email is required');
      }

      // Create request body - ONLY include otp_code as per API requirements
      final requestBody = {
        'otp_code': cleanOtp,
      };

      if (kDebugMode) {
        print('Request body: ${jsonEncode(requestBody)}');
      }

      // Create headers with verification token if available
      final headers = Map<String, String>.from(_headers);
      if (_verificationToken != null && method == 'phone') {
        headers['Authorization'] = 'Bearer $_verificationToken';
        headers['Content-Type'] = 'application/json';
        if (kDebugMode) {
          print('Added verification token to headers');
        }
      }

      // For email verification, add the email as a query parameter instead of in the body
      Uri uri;
      if (method == 'email') {
        uri = Uri.parse(
            '$baseUrl/auth/verify-otp?email=${Uri.encodeComponent(identifier.trim())}');
      } else {
        uri = Uri.parse(
            '$baseUrl/auth/verify-otp?phone_number=${Uri.encodeComponent(identifier.trim())}');
      }

      final response = await http.post(
        uri,
        headers: headers,
        body: jsonEncode(requestBody),
      );

      if (kDebugMode) {
        print('OTP verification response status: ${response.statusCode}');
        print('OTP verification response body: ${response.body}');
      }

      final data = jsonDecode(response.body);

      // More flexible response handling
      if (response.statusCode >= 200 && response.statusCode < 300) {
        // If verification returns a token, store it as the main auth token
        if (data['data'] != null && data['data']['token'] != null) {
          setAuthToken(data['data']['token']);
          if (kDebugMode) {
            print(
                'Auth token stored successfully: ${data['data']['token'].substring(0, 20)}...');
          }
        } else {
          if (kDebugMode) {
            print('No token in response data');
          }
        }

        // Clear the verification token after successful verification
        if (method == 'phone') {
          _verificationToken = null;
        }

        return data;
      } else {
        // Better error message handling
        String errorMessage = 'Failed to verify OTP';
        if (data['message'] != null) {
          errorMessage = data['message'];
        } else if (data['error'] != null) {
          errorMessage = data['error'];
        } else if (response.statusCode == 400) {
          errorMessage = 'Invalid OTP code';
        } else if (response.statusCode == 401) {
          errorMessage = 'OTP expired or invalid';
        } else if (response.statusCode >= 500) {
          errorMessage = 'Server error. Please try again later';
        }

        throw Exception(errorMessage);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Verify OTP error: $e');
      }
      if (_isLikelyNetworkError(e)) {
        throw Exception(_handleNetworkError(e));
      }
      rethrow;
    }
  }

  // Remove the separate verifyEmailOtp method and use the unified verifyOtp method instead
  Future<Map<String, dynamic>> verifyEmailOtp(String email, String otp) async {
    try {
      if (kDebugMode) {
        print(
            'Sending Email OTP verification request with email: $email, otp: $otp');
      }

      final requestBody = {
        'email': email,
        'otp': otp,
      };

      if (kDebugMode) {
        print('Request body: ${jsonEncode(requestBody)}');
      }

      final response = await http.post(
        Uri.parse('$baseUrl/auth/verify-email-otp'),
        headers: _headers, // Use standard headers
        body: jsonEncode(requestBody),
      );

      if (kDebugMode) {
        print('Email OTP verification response status: ${response.statusCode}');
        print('Email OTP verification response body: ${response.body}');
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        // If verification returns a token, store it
        if (data['data'] != null && data['data']['token'] != null) {
          setAuthToken(data['data']['token']);
          if (kDebugMode) {
            print(
                'Auth token stored successfully: ${data['data']['token'].substring(0, 20)}...');
          }
        }
        return data;
      } else {
        throw Exception(data['message'] ?? 'Email OTP verification failed');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Verify Email OTP error: $e');
      }
      if (_isLikelyNetworkError(e)) {
        throw Exception(_handleNetworkError(e));
      }
      rethrow;
    }
  }

  // Login
  Future<Map<String, dynamic>> login(
      String phoneNumber, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: _headers,
        body: jsonEncode({
          'phone_number': phoneNumber,
          'password': password,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        // If login returns a token, store it
        if (data['data'] != null && data['data']['token'] != null) {
          setAuthToken(data['data']['token']);
        }
        return data;
      } else {
        throw Exception(data['message'] ?? 'Login failed');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Login error: $e');
      }
      if (_isLikelyNetworkError(e)) {
        throw Exception(_handleNetworkError(e));
      }
      rethrow;
    }
  }

  // Add this method to the ApiService class
  Future<UserProfile> getUserProfile() async {
    try {
      // Check if we have an auth token
      if (_authToken == null) {
        throw Exception('Authentication token is missing. Please login first.');
      }

      final response = await http.get(
        Uri.parse('$baseUrl/profile'),
        headers: _headers, // This includes the Bearer token
      );

      if (kDebugMode) {
        print('Get profile response status: ${response.statusCode}');
        print('Get profile response body: ${response.body}');
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        // Parse the user profile from the response
        if (data['status'] == 'success' &&
            data['data'] != null &&
            data['data']['user_details'] != null) {
          return UserProfile.fromJson(data['data']['user_details']);
        } else {
          throw Exception('Profile data is missing from the response');
        }
      } else {
        // Handle error responses
        String errorMessage = 'Failed to get user profile';
        if (data['message'] != null) {
          errorMessage = data['message'];
        } else if (data['error'] != null) {
          errorMessage = data['error'];
        } else if (response.statusCode == 401) {
          errorMessage = 'Unauthorized. Please login again.';
          // Clear the auth token as it might be expired
          clearAuthToken();
        }

        throw Exception(errorMessage);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Get user profile error: $e');
      }
      if (_isLikelyNetworkError(e)) {
        throw Exception(_handleNetworkError(e));
      }
      rethrow;
    }
  }

  // Fetch games from the API
  Future<List<Game>> getGames() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/get-virtual-game'),
        headers: _headers,
      );

      if (kDebugMode) {
        print('Get games response status: ${response.statusCode}');
        print('Get games response body: ${response.body}');
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (data['data'] != null && data['data']['games'] != null) {
          // Convert the data to a list of Game objects
          final List<dynamic> gamesJson = data['data']['games'];
          return gamesJson.map((gameJson) {
            // Ensure banner URL is complete
            if (gameJson['banner'] != null &&
                !gameJson['banner'].toString().startsWith('http')) {
              gameJson['banner'] = '$baseUrl${gameJson['banner']}';
            }
            return Game.fromJson(gameJson);
          }).toList();
        } else {
          return [];
        }
      } else {
        // Handle error responses
        String errorMessage = 'Failed to get games';
        if (data['message'] != null) {
          errorMessage = data['message'];
        } else if (data['error'] != null) {
          errorMessage = data['error'];
        }

        throw Exception(errorMessage);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Get games error: $e');
      }
      if (_isLikelyNetworkError(e)) {
        throw Exception(_handleNetworkError(e));
      }
      rethrow;
    }
  }

  // Play a virtual game
  Future<String> playVirtualGame(String gameType) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/play-virtual-game'),
        headers: _headers,
        body: jsonEncode({
          'gameType': gameType,
        }),
      );

      if (kDebugMode) {
        print('Play virtual game response status: ${response.statusCode}');
        print('Play virtual game response body: ${response.body}');
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (data['status'] == 'success' &&
            data['data'] != null &&
            data['data']['game'] != null &&
            data['data']['game']['url'] != null) {
          return data['data']['game']['url'];
        } else {
          throw Exception('Invalid response format');
        }
      } else {
        // Handle error responses
        String errorMessage = 'Failed to play game';
        if (data['message'] != null) {
          errorMessage = data['message'];
        } else if (data['error'] != null) {
          errorMessage = data['error'];
        }

        throw Exception(errorMessage);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Play virtual game error: $e');
      }
      if (_isLikelyNetworkError(e)) {
        throw Exception(_handleNetworkError(e));
      }
      rethrow;
    }
  }

  // Initiate payment/deposit
  Future<String> initiatePayment(double amount) async {
    try {
      if (amount <= 0) {
        throw Exception('Amount must be greater than 0');
      }

      final response = await http.post(
        Uri.parse('$baseUrl/payment'),
        headers: _headers,
        body: jsonEncode({
          'amount': amount,
        }),
      );

      if (kDebugMode) {
        print('Payment response status: ${response.statusCode}');
        print('Payment response body: ${response.body}');
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (data['status'] == 'success' &&
            data['data'] != null &&
            data['data']['paymentInfo'] != null &&
            data['data']['paymentInfo']['checkoutLink'] != null) {
          return data['data']['paymentInfo']['checkoutLink'];
        } else {
          throw Exception('Invalid payment response format');
        }
      } else {
        // Handle error responses
        String errorMessage = 'Failed to initiate payment';
        if (data['message'] != null) {
          errorMessage = data['message'];
        } else if (data['error'] != null) {
          errorMessage = data['error'];
        }

        throw Exception(errorMessage);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Payment error: $e');
      }
      if (_isLikelyNetworkError(e)) {
        throw Exception(_handleNetworkError(e));
      }
      rethrow;
    }
  }

  // Update user profile
  Future<Map<String, dynamic>> updateUserProfile({
    String? fullname,
    String? email,
    String? phoneNumber,
  }) async {
    try {
      // Check if we have an auth token
      if (_authToken == null) {
        throw Exception('Authentication token is missing. Please login first.');
      }

      // Build request body with only provided fields
      final Map<String, dynamic> requestBody = {};
      if (fullname != null) requestBody['fullname'] = fullname;
      if (email != null) requestBody['email'] = email;
      if (phoneNumber != null) requestBody['phone_number'] = phoneNumber;

      final response = await http.put(
        Uri.parse('$baseUrl/profile'),
        headers: _headers,
        body: jsonEncode(requestBody),
      );

      if (kDebugMode) {
        print('Update profile response status: ${response.statusCode}');
        print('Update profile response body: ${response.body}');
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (data['status'] == 'success') {
          return data;
        } else {
          throw Exception(data['message'] ?? 'Failed to update profile');
        }
      } else {
        // Handle error responses
        String errorMessage = 'Failed to update profile';
        if (data['message'] != null) {
          errorMessage = data['message'];
        } else if (data['error'] != null) {
          errorMessage = data['error'];
        } else if (response.statusCode == 401) {
          errorMessage = 'Unauthorized. Please login again.';
          clearAuthToken();
        }

        throw Exception(errorMessage);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Update user profile error: $e');
      }
      if (_isLikelyNetworkError(e)) {
        throw Exception(_handleNetworkError(e));
      }
      rethrow;
    }
  }

  // Helper method to extract balance from wallet data
  double? _extractBalanceFromWalletData(Map<String, dynamic> walletData) {
    // Try different possible keys for balance
    final possibleKeys = [
      'wallet Balance',
      'wallet_balance',
      'balance',
      'amount',
      'total_balance',
      'available_balance',
      'current_balance'
    ];

    for (final key in possibleKeys) {
      if (walletData.containsKey(key)) {
        final value = walletData[key];
        if (kDebugMode) {
          print(
              'Get balance: Found balance with key "$key": $value (type: ${value.runtimeType})');
        }
        return _extractBalanceValue(value);
      }
    }

    if (kDebugMode) {
      print('Get balance: No balance key found in wallet data');
    }
    return null;
  }

  // Helper method to extract balance value from any data type
  double? _extractBalanceValue(dynamic value) {
    if (value == null) return null;

    if (value is num) {
      return value.toDouble();
    } else if (value is String) {
      // Try to parse string as number
      final parsed = double.tryParse(value);
      if (parsed != null) {
        return parsed;
      }
    }

    if (kDebugMode) {
      print(
          'Get balance: Could not extract balance from value: $value (type: ${value.runtimeType})');
    }
    return null;
  }

  // Helper method to search for balance in any data structure
  double? _searchForBalanceInData(dynamic data) {
    if (data == null) return null;

    if (data is Map) {
      // Search in map values
      for (final entry in data.entries) {
        final key = entry.key.toString().toLowerCase();
        if (key.contains('balance') || key.contains('amount')) {
          final result = _extractBalanceValue(entry.value);
          if (result != null) {
            if (kDebugMode) {
              print(
                  'Get balance: Found balance with key "${entry.key}": $result');
            }
            return result;
          }
        }
      }

      // If no balance key found, try to find any numeric value
      for (final entry in data.entries) {
        final result = _extractBalanceValue(entry.value);
        if (result != null && result > 0) {
          if (kDebugMode) {
            print(
                'Get balance: Found numeric value with key "${entry.key}": $result');
          }
          return result;
        }
      }
    } else if (data is List) {
      // Search in list
      for (final item in data) {
        final result = _searchForBalanceInData(item);
        if (result != null) return result;
      }
    }

    return null;
  }

  // Get wallet balance from dedicated endpoint
  Future<double> getWalletBalance() async {
    try {
      // Check if we have an auth token
      if (_authToken == null) {
        throw Exception('Authentication token is missing. Please login first.');
      }

      final response = await http.get(
        Uri.parse('$baseUrl/balance'),
        headers: _headers, // This includes the Bearer token
      );

      if (kDebugMode) {
        print('Get balance response status: ${response.statusCode}');
        print('Get balance response body: ${response.body}');
        print('Get balance response headers: ${response.headers}');
      }

      // Check if response is HTML instead of JSON
      if (response.body.trim().startsWith('<!DOCTYPE html>') ||
          response.body.trim().startsWith('<html>') ||
          response.body.trim().startsWith('<HTML>')) {
        throw Exception(
            'API server is returning HTML instead of JSON. The server may be down or experiencing issues.');
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (kDebugMode) {
          print('Get balance: Response status is 200');
          print('Get balance: Full data structure: $data');
          print('Get balance: data[status]: ${data['status']}');
          print('Get balance: data[data]: ${data['data']}');
        }

        // Parse the wallet balance from the response - try multiple structures
        double? balance;

        // Try different response structures
        if (data['status'] == 'success' && data['data'] != null) {
          if (data['data']['wallet'] != null) {
            // Structure: {status: success, data: {wallet: {balance: value}}}
            final walletData = data['data']['wallet'];
            if (kDebugMode) {
              print('Get balance: walletData: $walletData');
              print(
                  'Get balance: walletData keys: ${walletData.keys.toList()}');
            }

            balance = _extractBalanceFromWalletData(walletData);
          } else if (data['data']['balance'] != null) {
            // Structure: {status: success, data: {balance: value}}
            balance = _extractBalanceValue(data['data']['balance']);
            if (kDebugMode) {
              print('Get balance: Found balance in data.balance: $balance');
            }
          } else if (data['data'] is Map &&
              data['data'].containsKey('wallet_balance')) {
            // Structure: {status: success, data: {wallet_balance: value}}
            balance = _extractBalanceValue(data['data']['wallet_balance']);
            if (kDebugMode) {
              print(
                  'Get balance: Found balance in data.wallet_balance: $balance');
            }
          } else {
            // Try to find any numeric value in data
            if (kDebugMode) {
              print(
                  'Get balance: Searching for balance in data: ${data['data']}');
            }
            balance = _searchForBalanceInData(data['data']);
          }
        } else if (data['balance'] != null) {
          // Structure: {balance: value}
          balance = _extractBalanceValue(data['balance']);
          if (kDebugMode) {
            print('Get balance: Found balance in root: $balance');
          }
        } else {
          // Try to find any numeric value in the entire response
          if (kDebugMode) {
            print(
                'Get balance: Searching for balance in entire response: $data');
          }
          balance = _searchForBalanceInData(data);
        }

        if (balance != null) {
          if (kDebugMode) {
            print('Get balance: Final balance result: $balance');
          }
          return balance;
        } else {
          if (kDebugMode) {
            print('Get balance: No balance found in response');
            print('Get balance: Full response structure: $data');
          }
          throw Exception('Wallet balance data is missing from the response');
        }
      } else {
        // Handle error responses
        String errorMessage = 'Failed to get wallet balance';
        if (data['message'] != null) {
          errorMessage = data['message'];
        } else if (data['error'] != null) {
          errorMessage = data['error'];
        } else if (response.statusCode == 401) {
          errorMessage = 'Unauthorized. Please login again.';
          // Clear the auth token as it might be expired
          clearAuthToken();
        } else if (response.statusCode == 404) {
          // Wallet not found - this is expected for new users
          errorMessage = 'Wallet not found for this user.';
        }

        throw Exception(errorMessage);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Get wallet balance error: $e');
      }
      if (_isLikelyNetworkError(e)) {
        throw Exception(_handleNetworkError(e));
      }
      rethrow;
    }
  }

  // Fetch user tickets/games from the backend
  Future<List<Game>> getTickets() async {
    try {
      // Check if we have an auth token
      if (_authToken == null) {
        throw Exception('Authentication token is missing. Please login first.');
      }

      final response = await http.get(
        Uri.parse('$baseUrl/tickets'),
        headers: _headers,
      );
      if (kDebugMode) {
        print('Get tickets response status: ${response.statusCode}');
        print('Get tickets response body: ${response.body}');
      }

      // Check if response is HTML instead of JSON
      if (response.body.trim().startsWith('<!DOCTYPE html>') ||
          response.body.trim().startsWith('<html>') ||
          response.body.trim().startsWith('<HTML>')) {
        throw Exception(
            'API server is returning HTML instead of JSON. The server may be down or experiencing issues.');
      }

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['status'] == 'success') {
        if (kDebugMode) {
          print('Get tickets: Full data structure: $data');
          print('Get tickets: data[data]: ${data['data']}');
          print(
              'Get tickets: data[data][tickets]: ${data['data']?['tickets']}');
          print(
              'Get tickets: data[data][tickets][games]: ${data['data']?['tickets']?['games']}');
        }

        if (data['data'] != null &&
            data['data']['tickets'] != null &&
            data['data']['tickets']['games'] != null) {
          final List<dynamic> gamesJson = data['data']['tickets']['games'];
          if (kDebugMode) {
            print(
                'Get tickets: Found ${gamesJson.length} games in data.tickets.games');
            if (gamesJson.isNotEmpty) {
              print('Get tickets: First game: ${gamesJson.first}');
            }
          }
          return gamesJson.map((gameJson) {
            // Ensure banner URL is complete
            if (gameJson['banner'] != null &&
                !gameJson['banner'].toString().startsWith('http')) {
              gameJson['banner'] = '$baseUrl${gameJson['banner']}';
            }
            return Game.fromJson(gameJson);
          }).toList();
        } else {
          if (kDebugMode) {
            print('Get tickets: No games found in response');
            print('Get tickets: data[data]: ${data['data']}');
            if (data['data'] != null) {
              print(
                  'Get tickets: data[data] keys: ${data['data'].keys.toList()}');
            }
          }
          return [];
        }
      } else if (response.statusCode == 401) {
        // Clear the auth token as it might be expired
        clearAuthToken();
        throw Exception('Unauthorized. Please login again.');
      } else {
        throw Exception(data['message'] ?? 'Failed to fetch tickets');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Get tickets error: ${e.toString()}');
      }
      if (_isLikelyNetworkError(e)) {
        throw Exception(_handleNetworkError(e));
      }
      rethrow;
    }
  }

  // Fetch winners from the backend
  Future<List<Winner>> getWinners() async {
    try {
      if (kDebugMode) {
        print('🏆 === GET WINNERS API CALL ===');
        print('📍 URL: $baseUrl/winners');
        print('📤 Headers: $_headers');
      }

      // Check if we have an auth token
      if (_authToken == null) {
        throw Exception('Authentication token is missing. Please login first.');
      }

      final response = await http.get(
        Uri.parse('$baseUrl/winners'),
        headers: _headers,
      );

      if (kDebugMode) {
        print('📊 Response status: ${response.statusCode}');
        print('📄 Response body: ${response.body}');
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['status'] == 'success') {
        if (kDebugMode) {
          print('✅ API call successful, parsing winners response...');
          print('📊 Data structure: ${data['data'].keys.toList()}');
          print('📈 Logs count: ${data['data']['logs']?.length ?? 0}');
        }

        // Your API response has data.data.logs directly (not data.data.logs.winners)
        final winners = data['data']?['logs'] ?? [];

        if (kDebugMode) {
          print('🏆 Found ${winners.length} winners');
          if (winners.isNotEmpty) {
            print('🏆 First winner: ${winners.first}');
          }
        }

        return List<Winner>.from(
            winners.map((winner) => Winner.fromJson(winner)));
      } else if (response.statusCode == 401) {
        // Clear the auth token as it might be expired
        clearAuthToken();
        throw Exception('Unauthorized. Please login again.');
      } else {
        throw Exception(data['message'] ?? 'Failed to fetch winners');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Get winners error: ${e.toString()}');
      }
      if (_isLikelyNetworkError(e)) {
        throw Exception(_handleNetworkError(e));
      }
      rethrow;
    }
  }

  // Get user tickets
  Future<TicketResponse> getUserTickets() async {
    try {
      if (kDebugMode) {
        print('🎫 === GET USER TICKETS API CALL ===');
        print('📍 URL: $baseUrl/tickets');
        print('📤 Headers: $_headers');
      }

      final response = await http.get(
        Uri.parse('$baseUrl/tickets'),
        headers: _headers,
      );

      if (kDebugMode) {
        print('📊 Response status: ${response.statusCode}');
        print('📄 Response body: ${response.body}');
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['status'] == 'success') {
        if (kDebugMode) {
          print('✅ API call successful, parsing ticket response...');
        }
        return TicketResponse.fromJson(data['data']);
      } else {
        throw Exception(data['message'] ?? 'Failed to fetch tickets');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Get tickets error: ${e.toString()}');
      }
      if (_isLikelyNetworkError(e)) {
        throw Exception(_handleNetworkError(e));
      }
      rethrow;
    }
  }

  // Create a new ticket
  Future<Ticket> createTicket({
    required String gameName,
    required double amount,
    required int ticketCount,
  }) async {
    try {
      if (kDebugMode) {
        print('Creating ticket with URL: $baseUrl/tickets');
        print('Headers: $_headers');
        print(
            'Auth token: ${_authToken != null ? _authToken!.substring(0, 20) + "..." : "null"}');
      }

      final requestBody = {
        'game_id': gameName, // Changed from game_name to game_id
        'quantity': ticketCount
            .toString(), // Ensure it's a string as backend might expect
        'amount':
            amount.toString(), // Ensure it's a string as backend might expect
      };

      if (kDebugMode) {
        print('Request body: ${jsonEncode(requestBody)}');
      }

      final response = await http.post(
        Uri.parse('$baseUrl/tickets'),
        headers: _headers,
        body: jsonEncode(requestBody),
      );

      if (kDebugMode) {
        print('Create ticket response status: ${response.statusCode}');
        print('Create ticket response body: ${response.body}');
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 201 || response.statusCode == 200) {
        if (data['status'] == 'success' && data['data'] != null) {
          // Handle nested response structure for Oshofri games
          if (data['data']['ticket'] != null) {
            return Ticket.fromJson(data['data']['ticket']);
          } else {
            return Ticket.fromJson(data['data']);
          }
        } else {
          throw Exception(data['message'] ?? 'Failed to create ticket');
        }
      } else {
        // Provide more detailed error information
        String errorMessage = 'Failed to create ticket';
        if (data['message'] != null) {
          errorMessage = data['message'];
        } else if (data['error'] != null) {
          errorMessage = data['error'];
        }

        if (kDebugMode) {
          print('Ticket creation failed with status: ${response.statusCode}');
          print('Response body: ${response.body}');
        }

        throw Exception(errorMessage);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Create ticket error: ${e.toString()}');
      }
      if (_isLikelyNetworkError(e)) {
        throw Exception(_handleNetworkError(e));
      }
      rethrow;
    }
  }

  // Get banks for withdrawal
  Future<Map<String, dynamic>> getBanks() async {
    try {
      if (kDebugMode) {
        print('Fetching banks from: $baseUrl/banks');
        print('Headers: $_headers');
      }

      final response = await http.get(
        Uri.parse('$baseUrl/banks'),
        headers: _headers,
      );

      if (kDebugMode) {
        print('Get banks response status: ${response.statusCode}');
        print('Get banks response body: ${response.body}');
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return data;
      } else {
        String errorMessage = 'Failed to fetch banks';
        if (data['message'] != null) {
          errorMessage = data['message'];
        } else if (data['error'] != null) {
          errorMessage = data['error'];
        } else if (response.statusCode == 401) {
          errorMessage = 'Unauthorized. Please login again.';
          clearAuthToken();
        }

        throw Exception(errorMessage);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Get banks error: $e');
      }
      if (_isLikelyNetworkError(e)) {
        throw Exception(_handleNetworkError(e));
      }
      rethrow;
    }
  }

  // Get user transactions - SIMPLE VERSION
  Future<SimpleTransactionResponse> getTransactionsSimple(
      {int page = 1, int limit = 10}) async {
    try {
      if (kDebugMode) {
        print('🚨 === SIMPLE TRANSACTION API CALL ===');
        print('📍 URL: $baseUrl/transactions?page=$page&limit=$limit');
        print('📤 Headers: $_headers');
      }

      final response = await http.get(
        Uri.parse('$baseUrl/transactions?page=$page&limit=$limit'),
        headers: _headers,
      );

      if (kDebugMode) {
        print('📊 Response status: ${response.statusCode}');
        print('📄 Response body: ${response.body}');
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (data['status'] == 'success' && data['data'] != null) {
          if (kDebugMode) {
            print('✅ Using simple response format');
          }
          return SimpleTransactionResponse.fromJson(data['data']);
        } else {
          throw Exception(
              'Invalid response format: ${data['message'] ?? 'Unknown error'}');
        }
      } else {
        throw Exception('API Error: ${response.statusCode}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ SIMPLE TRANSACTION API ERROR: $e');
      }
      rethrow;
    }
  }

  // Get user transactions
  Future<TransactionResponse> getTransactions(
      {int page = 1, int limit = 10}) async {
    try {
      if (kDebugMode) {
        print(
            'Fetching transactions from: $baseUrl/transactions?page=$page&limit=$limit');
        print('Headers: $_headers');
        print('Auth token: $_authToken');
      }

      final response = await http.get(
        Uri.parse('$baseUrl/transactions?page=$page&limit=$limit'),
        headers: _headers,
      );

      if (kDebugMode) {
        print('🌐 === TRANSACTION API RESPONSE DEBUG ===');
        print('📍 Request URL: $baseUrl/transactions?page=$page&limit=$limit');
        print('📤 Request headers: $_headers');
        print('📊 Response status: ${response.statusCode}');
        print('📋 Response headers: ${response.headers}');
        print('📄 Response body: ${response.body}');
        print('🔍 Response body length: ${response.body.length}');
        print('==========================================');
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        // Handle different response formats
        Map<String, dynamic> responseData;

        if (data['status'] == 'success' && data['data'] != null) {
          // Standard format: { status: "success", data: {...} }
          responseData = data['data'];
          if (kDebugMode) {
            print('✅ Using standard response format');
            print('📊 Data structure: ${responseData.keys.toList()}');
            print('📈 Total items: ${responseData['totalItems']}');
            print('📄 Current page: ${responseData['currentPage']}');
            print('📚 Total pages: ${responseData['totalPages']}');
            print(
                '🔢 Transactions count: ${responseData['transactions']?.length ?? 0}');
          }
        } else if (data['success'] == true && data['data'] != null) {
          // Alternative format: { success: true, data: {...} }
          responseData = data['data'];
          if (kDebugMode) {
            print('Using alternative response format');
          }
        } else if (data['transactions'] != null) {
          // Direct format: { transactions: [...], total: ..., ... }
          responseData = data;
          if (kDebugMode) {
            print('Using direct response format');
          }
        } else if (data is List) {
          // Array format: [...]
          responseData = {
            'transactions': data,
            'totalItems': data.length,
            'currentPage': 1,
            'totalPages': 1,
          };
          if (kDebugMode) {
            print('Using array response format');
          }
        } else {
          if (kDebugMode) {
            print('Invalid response format:');
            print('Status: ${data['status']}');
            print('Success: ${data['success']}');
            print('Data: ${data['data']}');
            print('Full response: $data');
          }
          throw Exception(
              'Invalid response format: ${data['message'] ?? 'Unknown error'}');
        }

        return TransactionResponse.fromJson(responseData);
      } else {
        String errorMessage = 'Failed to fetch transactions';
        if (data['message'] != null) {
          errorMessage = data['message'];
        } else if (data['error'] != null) {
          errorMessage = data['error'];
        } else if (response.statusCode == 401) {
          errorMessage = 'Unauthorized. Please login again.';
          clearAuthToken();
        } else if (response.statusCode == 403) {
          errorMessage = 'Access denied. Please check your permissions.';
        } else if (response.statusCode == 404) {
          errorMessage = 'Transactions endpoint not found.';
        } else if (response.statusCode >= 500) {
          errorMessage = 'Server error. Please try again later.';
        }

        if (kDebugMode) {
          print('Error response: $errorMessage');
          print('Status code: ${response.statusCode}');
          print('Response body: ${response.body}');
        }

        throw Exception(errorMessage);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Get transactions error: $e');
        if (e is FormatException) {
          print('Format exception details: ${e.message}');
          print('Source: ${e.source}');
          print('Offset: ${e.offset}');
        }
      }
      if (_isLikelyNetworkError(e)) {
        throw Exception(_handleNetworkError(e));
      }
      rethrow;
    }
  }

  // Test API connection
  Future<bool> testApiConnection() async {
    try {
      if (kDebugMode) {
        print('Testing API connection to: $baseUrl');
      }

      final response = await http
          .get(
            Uri.parse('$baseUrl/health'),
            headers: _headers,
          )
          .timeout(const Duration(seconds: 10));

      if (kDebugMode) {
        print('API connection test response status: ${response.statusCode}');
        print('API connection test response body: ${response.body}');
      }

      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (e) {
      if (kDebugMode) {
        print('API connection test failed: $e');
      }
      return false;
    }
  }

  // Save contact info to SharedPreferences as backup
  Future<void> _saveResetContactInfo(String contactInfo, bool isEmail) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('reset_contact_info', contactInfo);
      await prefs.setBool('reset_is_email', isEmail);
      if (kDebugMode) {
        print('💾 Saved to SharedPreferences: $contactInfo (isEmail: $isEmail)');
      }
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ Failed to save to SharedPreferences: $e');
      }
    }
  }

  // Load contact info from SharedPreferences
  Future<void> _loadResetContactInfo() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _resetContactInfo = prefs.getString('reset_contact_info');
      _resetIsEmail = prefs.getBool('reset_is_email');
      if (kDebugMode) {
        print('📂 Loaded from SharedPreferences: $_resetContactInfo (isEmail: $_resetIsEmail)');
      }
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ Failed to load from SharedPreferences: $e');
      }
    }
  }

  // Clear contact info from SharedPreferences
  Future<void> _clearResetContactInfo() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('reset_contact_info');
      await prefs.remove('reset_is_email');
      if (kDebugMode) {
        print('🗑️ Cleared from SharedPreferences');
      }
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ Failed to clear from SharedPreferences: $e');
      }
    }
  }

  // Forgot password - Step 1: Request password reset
  Future<Map<String, dynamic>> forgotPassword(String contactInfo,
      {bool isEmail = false}) async {
    try {
      // Store contact info for later use (OTP verification)
      _resetContactInfo = contactInfo;
      _resetIsEmail = isEmail;
      
      // Also save to SharedPreferences as backup
      await _saveResetContactInfo(contactInfo, isEmail);
      
      if (kDebugMode) {
        print('=== FORGOT PASSWORD REQUEST DEBUG ===');
        print('ApiService instance: ${identityHashCode(this)}');
        print('Contact Info: $contactInfo');
        print('Is Email: $isEmail');
        print('✅ Stored in memory: $_resetContactInfo (isEmail: $_resetIsEmail)');
        print('Request URL: $baseUrl/auth/forgot-password');
        print('Request headers: $_headers');
      }

      final requestBody =
          isEmail ? {'email': contactInfo} : {'phone_number': contactInfo};

      if (kDebugMode) {
        print('=== REQUEST BODY ===');
        print('Raw body: $requestBody');
        print('JSON body: ${jsonEncode(requestBody)}');
        print('Phone format being sent: $contactInfo');
        print('=====================================');
      }

      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/forgot-password'),
            headers: _headers,
            body: jsonEncode(requestBody),
          )
          .timeout(const Duration(seconds: 30));

      if (kDebugMode) {
        print('Forgot password response status: ${response.statusCode}');
        print('Forgot password response body: ${response.body}');
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (kDebugMode) {
          print('=== FORGOT PASSWORD RESPONSE DEBUG ===');
          print('Full response data: $data');
          print('Response keys: ${data.keys.toList()}');
          print('data["data"]: ${data['data']}');
          print('data["data"]["token"]: ${data['data']?['token']}');
          print('data["token"]: ${data['token']}');
          print('data["resetToken"]: ${data['resetToken']}');
          print('data["verification_token"]: ${data['verification_token']}');
        }
        
        // Try to extract token from different possible locations
        String? token;
        
        // Try: data.data.token
        if (data['data'] != null && data['data']['token'] != null) {
          token = data['data']['token'];
          if (kDebugMode) print('✅ Token found at: data.data.token');
        }
        // Try: data.token
        else if (data['token'] != null) {
          token = data['token'];
          if (kDebugMode) print('✅ Token found at: data.token');
        }
        // Try: data.resetToken
        else if (data['resetToken'] != null) {
          token = data['resetToken'];
          if (kDebugMode) print('✅ Token found at: data.resetToken');
        }
        // Try: data.verification_token
        else if (data['verification_token'] != null) {
          token = data['verification_token'];
          if (kDebugMode) print('✅ Token found at: data.verification_token');
        }
        // Try: data.data.reset_token
        else if (data['data'] != null && data['data']['reset_token'] != null) {
          token = data['data']['reset_token'];
          if (kDebugMode) print('✅ Token found at: data.data.reset_token');
        }
        
        if (token != null && token.isNotEmpty) {
          _verificationToken = token;
          if (kDebugMode) {
            print('✅ Reset token stored successfully');
            print('✅ Token preview: ${_verificationToken!.substring(0, 20)}...');
          }
        } else {
          if (kDebugMode) {
            print('⚠️ WARNING: No token returned in forgot-password response!');
            print('⚠️ Checked locations: data.data.token, data.token, data.resetToken, data.verification_token');
            print('⚠️ Backend may send OTP directly without token, or token is in different location');
          }
        }
        return data;
      } else {
        String errorMessage = 'Failed to request password reset';
        if (data['message'] != null) {
          errorMessage = data['message'];
        } else if (data['error'] != null) {
          errorMessage = data['error'];
        } else if (response.statusCode == 400) {
          errorMessage = 'Invalid contact information provided';
        } else if (response.statusCode == 404) {
          errorMessage = 'Account not found with the provided information';
        } else if (response.statusCode >= 500) {
          errorMessage = 'Server error. Please try again later';
        }
        throw Exception(errorMessage);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Forgot password error: $e');
      }
      if (_isLikelyNetworkError(e)) {
        throw Exception(_handleNetworkError(e));
      }
      rethrow;
    }
  }

  // Forgot password - Step 2: Request password reset OTP
  Future<Map<String, dynamic>> requestPasswordResetOtp() async {
    try {
      if (kDebugMode) {
        print('=== REQUEST PASSWORD RESET OTP DEBUG ===');
        print('Requesting password reset OTP');
        print('Request URL: $baseUrl/auth/request-password-reset-otp');
        print('Verification token exists: ${_verificationToken != null}');
        if (_verificationToken != null) {
          print('Verification token preview: ${_verificationToken!.substring(0, 20)}...');
        } else {
          print('⚠️ ERROR: No verification token available!');
          print('⚠️ The forgot-password endpoint must return a token');
        }
      }

      // Create headers with reset token if available
      final headers = Map<String, String>.from(_headers);
      if (_verificationToken != null) {
        headers['Authorization'] = 'Bearer $_verificationToken';
        if (kDebugMode) {
          print('✅ Using reset token for OTP request');
        }
      } else {
        if (kDebugMode) {
          print('❌ Cannot proceed without verification token!');
        }
        throw Exception(
          'No verification token available. Please restart the password reset process.');
      }

      final response = await http
          .get(
            Uri.parse('$baseUrl/auth/request-password-reset-otp'),
            headers: headers,
          )
          .timeout(const Duration(seconds: 30));

      if (kDebugMode) {
        print(
            'Request password reset OTP response status: ${response.statusCode}');
        print('Request password reset OTP response body: ${response.body}');
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return data;
      } else {
        String errorMessage = 'Failed to request password reset OTP';
        if (data['message'] != null) {
          errorMessage = data['message'];
        } else if (data['error'] != null) {
          errorMessage = data['error'];
        } else if (response.statusCode == 401) {
          errorMessage =
              'Unauthorized. Please try the forgot password process again';
        } else if (response.statusCode >= 500) {
          errorMessage = 'Server error. Please try again later';
        }
        throw Exception(errorMessage);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Request password reset OTP error: $e');
      }
      if (_isLikelyNetworkError(e)) {
        throw Exception(_handleNetworkError(e));
      }
      rethrow;
    }
  }

  // Forgot password - Step 3: Verify password reset OTP
  Future<Map<String, dynamic>> verifyPasswordResetOtp(String otp) async {
    try {
      // Try to load contact info from SharedPreferences if not in memory
      if (_resetContactInfo == null) {
        if (kDebugMode) {
          print('ℹ️ Contact info not in memory, trying SharedPreferences...');
        }
        await _loadResetContactInfo();
      }
      
      if (kDebugMode) {
        print('=== VERIFY PASSWORD RESET OTP DEBUG ===');
        print('ApiService instance: ${identityHashCode(this)}');
        print('Verifying password reset OTP: $otp');
        print('Request URL: $baseUrl/auth/verify-password-reset-otp');
        print('Verification token exists: ${_verificationToken != null}');
        print('Reset contact info exists: ${_resetContactInfo != null}');
        print('Reset contact info: $_resetContactInfo (isEmail: $_resetIsEmail)');
        
        if (_resetContactInfo != null) {
          print('✅ GOOD: Contact info is available');
        } else {
          print('❌ ERROR: Contact info is null even after loading from SharedPreferences!');
          print('❌ This means Step 1 (forgot-password) was not called or failed');
        }
      }

      // Build request body - ONLY send otp_code
      // Backend uses the token in Authorization header to identify the user
      // It does NOT want email or phone_number in the request body
      final requestBody = {
        'otp_code': otp.trim(),
      };

      if (kDebugMode) {
        print('Request body: ${jsonEncode(requestBody)}');
        print('ℹ️ Backend identifies user from Authorization token, not from email/phone in body');
      }

      // Create headers with reset token if available (but don't fail if missing)
      final headers = Map<String, String>.from(_headers);
      if (_verificationToken != null) {
        headers['Authorization'] = 'Bearer $_verificationToken';
        if (kDebugMode) {
          print('✅ Using reset token for OTP verification');
        }
      } else {
        if (kDebugMode) {
          print('ℹ️ No verification token - using contact info for authentication');
        }
      }

      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/verify-password-reset-otp'),
            headers: headers,
            body: jsonEncode(requestBody),
          )
          .timeout(const Duration(seconds: 30));

      if (kDebugMode) {
        print(
            'Verify password reset OTP response status: ${response.statusCode}');
        print('Verify password reset OTP response body: ${response.body}');
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        // Store the new token for setting password
        if (data['data'] != null && data['data']['token'] != null) {
          _verificationToken = data['data']['token'];
          if (kDebugMode) {
            print(
                'New reset token stored: ${_verificationToken!.substring(0, 20)}...');
          }
        }
        return data;
      } else {
        String errorMessage = 'Failed to verify password reset OTP';
        if (data['message'] != null) {
          errorMessage = data['message'];
        } else if (data['error'] != null) {
          errorMessage = data['error'];
        } else if (response.statusCode == 400) {
          errorMessage = 'Invalid OTP code';
        } else if (response.statusCode == 401) {
          errorMessage = 'OTP expired or invalid. Please request a new one';
        } else if (response.statusCode >= 500) {
          errorMessage = 'Server error. Please try again later';
        }
        throw Exception(errorMessage);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Verify password reset OTP error: $e');
      }
      if (_isLikelyNetworkError(e)) {
        throw Exception(_handleNetworkError(e));
      }
      rethrow;
    }
  }

  // Forgot password - Step 4: Set new password
  Future<Map<String, dynamic>> setNewPassword(String newPassword) async {
    try {
      if (kDebugMode) {
        print('Setting new password');
        print('Request URL: $baseUrl/auth/set-new-password');
      }

      // Backend expects 'new_password' field based on error message
      final requestBody = {
        'new_password': newPassword,
        'confirm_password': newPassword,
      };

      if (kDebugMode) {
        print('Request body: ${jsonEncode(requestBody)}');
      }

      // Create headers with reset token
      final headers = Map<String, String>.from(_headers);
      if (_verificationToken != null) {
        headers['Authorization'] = 'Bearer $_verificationToken';
        if (kDebugMode) {
          print('Using reset token for setting new password');
        }
      }

      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/set-new-password'),
            headers: headers,
            body: jsonEncode(requestBody),
          )
          .timeout(const Duration(seconds: 30));

      if (kDebugMode) {
        print('Set new password response status: ${response.statusCode}');
        print('Set new password response body: ${response.body}');
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        // Clear the verification token and contact info after successful password reset
        _verificationToken = null;
        _resetContactInfo = null;
        _resetIsEmail = null;
        await _clearResetContactInfo(); // Clear from SharedPreferences too
        if (kDebugMode) {
          print('✅ Password reset successful - cleared all reset data');
        }
        return data;
      } else {
        String errorMessage = 'Failed to set new password';
        if (data['message'] != null) {
          errorMessage = data['message'];
        } else if (data['error'] != null) {
          errorMessage = data['error'];
        } else if (response.statusCode == 400) {
          errorMessage = 'Invalid password format';
        } else if (response.statusCode == 401) {
          errorMessage =
              'Unauthorized. Please try the forgot password process again';
        } else if (response.statusCode >= 500) {
          errorMessage = 'Server error. Please try again later';
        }
        throw Exception(errorMessage);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Set new password error: $e');
      }
      if (_isLikelyNetworkError(e)) {
        throw Exception(_handleNetworkError(e));
      }
      rethrow;
    }
  }

  // Validate bank account
  Future<Map<String, dynamic>> validateBankAccount({
    required String accountNumber,
    required String bankCode,
    String? bankName,
  }) async {
    try {
      if (kDebugMode) {
        print(
            'Validating bank account: $accountNumber, bank: $bankCode, name: $bankName');
        print('Request URL: $baseUrl/validate-bank-account');
      }

      final requestBody = {
        'account_number': accountNumber,
        'bank_code': bankCode,
        if (bankName != null) 'bank_name': bankName,
      };

      if (kDebugMode) {
        print('Request body: ${jsonEncode(requestBody)}');
      }

      final response = await http.post(
        Uri.parse('$baseUrl/validate-bank-account'),
        headers: _headers,
        body: jsonEncode(requestBody),
      );

      if (kDebugMode) {
        print('Validate bank account response status: ${response.statusCode}');
        print('Validate bank account response body: ${response.body}');
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return data;
      } else {
        String errorMessage = 'Failed to validate bank account';
        if (data['message'] != null) {
          errorMessage = data['message'];
        } else if (data['error'] != null) {
          errorMessage = data['error'];
        } else if (response.statusCode == 401) {
          errorMessage = 'Unauthorized. Please login again.';
          clearAuthToken();
        }

        throw Exception(errorMessage);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Validate bank account error: $e');
      }
      if (_isLikelyNetworkError(e)) {
        throw Exception(_handleNetworkError(e));
      }
      rethrow;
    }
  }

  // Withdraw funds
  Future<Map<String, dynamic>> withdraw({
    required double amount,
    required String accountNumber,
    required String bankCode,
    required String accountName,
    String? narration,
  }) async {
    try {
      if (kDebugMode) {
        print('Initiating withdrawal: ₦$amount to $accountName');
        print('Request URL: $baseUrl/withdraw');
      }

      final requestBody = {
        'amount': amount,
        'account_number': accountNumber,
        'bank_code': bankCode,
        'account_name': accountName,
        if (narration != null) 'narration': narration,
      };

      if (kDebugMode) {
        print('Request body: ${jsonEncode(requestBody)}');
      }

      final response = await http.post(
        Uri.parse('$baseUrl/withdraw'),
        headers: _headers,
        body: jsonEncode(requestBody),
      );

      if (kDebugMode) {
        print('Withdraw response status: ${response.statusCode}');
        print('Withdraw response body: ${response.body}');
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        return data;
      } else {
        String errorMessage = 'Failed to process withdrawal';
        if (data['message'] != null) {
          errorMessage = data['message'];
        } else if (data['error'] != null) {
          errorMessage = data['error'];
        } else if (response.statusCode == 400) {
          errorMessage = 'Invalid withdrawal request';
        } else if (response.statusCode == 401) {
          errorMessage = 'Unauthorized. Please login again.';
          clearAuthToken();
        } else if (response.statusCode == 422) {
          errorMessage = 'Insufficient balance or invalid amount';
        }

        throw Exception(errorMessage);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Withdraw error: $e');
      }
      if (_isLikelyNetworkError(e)) {
        throw Exception(_handleNetworkError(e));
      }
      rethrow;
    }
  }

  // Get saved bank accounts
  Future<List<Map<String, dynamic>>> getSavedAccounts() async {
    try {
      if (kDebugMode) {
        print('Fetching saved bank accounts');
        print('Request URL: $baseUrl/saved-accounts');
      }

      final response = await http.get(
        Uri.parse('$baseUrl/saved-accounts'),
        headers: _headers,
      );

      if (kDebugMode) {
        print('Get saved accounts response status: ${response.statusCode}');
        print('Get saved accounts response body: ${response.body}');
      }

      // Check if response is HTML instead of JSON
      if (response.body.trim().startsWith('<!DOCTYPE html>') ||
          response.body.trim().startsWith('<html>') ||
          response.body.trim().startsWith('<HTML>')) {
        throw Exception(
            'API server is returning HTML instead of JSON. The server may be down or experiencing issues.');
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (data['status'] == 'success' && data['data'] != null) {
          // Handle different response structures
          List<dynamic> accounts;
          if (data['data']['accounts'] != null) {
            // Structure: {status: success, data: {accounts: [...]}}
            accounts = data['data']['accounts'];
            if (kDebugMode) {
              print(
                  'Get saved accounts: Found accounts in data.accounts: ${accounts.length} accounts');
            }
          } else if (data['data'] is List) {
            // Structure: {status: success, data: [...]}
            accounts = data['data'];
            if (kDebugMode) {
              print(
                  'Get saved accounts: Found accounts in data: ${accounts.length} accounts');
            }
          } else {
            if (kDebugMode) {
              print(
                  'Get saved accounts: No accounts found in response data: ${data['data']}');
            }
            return [];
          }
          return accounts.cast<Map<String, dynamic>>();
        } else {
          if (kDebugMode) {
            print(
                'Get saved accounts: Response status not success or data is null');
            print(
                'Get saved accounts: Status: ${data['status']}, Data: ${data['data']}');
          }
          return [];
        }
      } else {
        String errorMessage = 'Failed to fetch saved accounts';
        if (data['message'] != null) {
          errorMessage = data['message'];
        } else if (data['error'] != null) {
          errorMessage = data['error'];
        } else if (response.statusCode == 401) {
          errorMessage = 'Unauthorized. Please login again.';
          clearAuthToken();
        }

        throw Exception(errorMessage);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Get saved accounts error: $e');
      }
      if (_isLikelyNetworkError(e)) {
        throw Exception(_handleNetworkError(e));
      }
      rethrow;
    }
  }

  // Delete saved bank account
  Future<bool> deleteSavedAccount(int accountId) async {
    try {
      if (kDebugMode) {
        print('Deleting saved account: $accountId');
        print('Request URL: $baseUrl/saved-accounts/$accountId');
      }

      final response = await http.delete(
        Uri.parse('$baseUrl/saved-accounts/$accountId'),
        headers: _headers,
      );

      if (kDebugMode) {
        print('Delete saved account response status: ${response.statusCode}');
        print('Delete saved account response body: ${response.body}');
      }

      if (response.statusCode == 200 || response.statusCode == 204) {
        return true;
      } else {
        final data = jsonDecode(response.body);
        String errorMessage = 'Failed to delete saved account';
        if (data['message'] != null) {
          errorMessage = data['message'];
        } else if (data['error'] != null) {
          errorMessage = data['error'];
        } else if (response.statusCode == 401) {
          errorMessage = 'Unauthorized. Please login again.';
          clearAuthToken();
        } else if (response.statusCode == 404) {
          errorMessage = 'Account not found';
        }

        throw Exception(errorMessage);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Delete saved account error: $e');
      }
      if (_isLikelyNetworkError(e)) {
        throw Exception(_handleNetworkError(e));
      }
      rethrow;
    }
  }

  // Get LuckyBag games
  Future<List<Game>> getLuckyBagGames() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/games'),
        headers: _headers,
      );

      if (kDebugMode) {
        print('Get LuckyBag games response status: ${response.statusCode}');
        print('Get LuckyBag games response body: ${response.body}');
        print('Get LuckyBag games response headers: ${response.headers}');
      }

      // Check if response is HTML instead of JSON
      if (response.body.trim().startsWith('<!DOCTYPE html>') ||
          response.body.trim().startsWith('<html>') ||
          response.body.trim().startsWith('<HTML>')) {
        throw Exception(
            'API server is returning HTML instead of JSON. The server may be down or experiencing issues.');
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (kDebugMode) {
          print('Get LuckyBag games: Response status is 200');
          print('Get LuckyBag games: Full data structure: $data');
          print('Get LuckyBag games: data[status]: ${data['status']}');
          print('Get LuckyBag games: data[data]: ${data['data']}');
        }

        if (data['data'] != null && data['data']['formattedGames'] != null) {
          // Convert the data to a list of Game objects
          final List<dynamic> gamesJson = data['data']['formattedGames'];
          if (kDebugMode) {
            print(
                'Get LuckyBag games: Found ${gamesJson.length} games in data.formattedGames');
            if (gamesJson.isNotEmpty) {
              print('Get LuckyBag games: First game: ${gamesJson.first}');
            }
          }
          return gamesJson.map((gameJson) {
            if (kDebugMode) {
              print('API Service: Mapping LuckyBag game JSON: $gameJson');
            }

            // Ensure banner URL is complete
            if (gameJson['banner'] != null &&
                !gameJson['banner'].toString().startsWith('http')) {
              gameJson['banner'] = '$baseUrl${gameJson['banner']}';
            }

            final game = Game.fromJson(gameJson);

            if (kDebugMode) {
              print(
                  'API Service: Created LuckyBag game: ${game.name} (${game.id})');
            }

            return game;
          }).toList();
        } else {
          if (kDebugMode) {
            print('Get LuckyBag games: No games found in response');
            print('Get LuckyBag games: data[data]: ${data['data']}');
            if (data['data'] != null) {
              print(
                  'Get LuckyBag games: data[data] keys: ${data['data'].keys.toList()}');
            }
          }
          return [];
        }
      } else {
        // Handle error responses
        String errorMessage = 'Failed to get LuckyBag games';
        if (data['message'] != null) {
          errorMessage = data['message'];
        } else if (data['error'] != null) {
          errorMessage = data['error'];
        }

        throw Exception(errorMessage);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Get LuckyBag games error: $e');
      }
      if (_isLikelyNetworkError(e)) {
        throw Exception(_handleNetworkError(e));
      }
      rethrow;
    }
  }

  // Withdraw to saved account
  Future<Map<String, dynamic>> withdrawToSavedAccount({
    required double amount,
    required int bankAccountId,
  }) async {
    try {
      if (kDebugMode) {
        print(
            'Withdrawing to saved account: ₦$amount to account ID: $bankAccountId');
        print('Request URL: $baseUrl/withdraw-to-saved-account');
      }

      final requestBody = {
        'amount': amount,
        'bank_account_id': bankAccountId,
      };

      if (kDebugMode) {
        print('Request body: ${jsonEncode(requestBody)}');
      }

      final response = await http.post(
        Uri.parse('$baseUrl/withdraw-to-saved-account'),
        headers: _headers,
        body: jsonEncode(requestBody),
      );

      if (kDebugMode) {
        print(
            'Withdraw to saved account response status: ${response.statusCode}');
        print('Withdraw to saved account response body: ${response.body}');
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        return data;
      } else {
        String errorMessage = 'Failed to process withdrawal to saved account';
        if (data['message'] != null) {
          errorMessage = data['message'];
        } else if (data['error'] != null) {
          errorMessage = data['error'];
        } else if (response.statusCode == 400) {
          errorMessage = 'Invalid withdrawal request';
        } else if (response.statusCode == 401) {
          errorMessage = 'Unauthorized. Please login again.';
          clearAuthToken();
        } else if (response.statusCode == 422) {
          errorMessage = 'Insufficient balance or invalid amount';
        }

        throw Exception(errorMessage);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Withdraw to saved account error: $e');
      }
      if (_isLikelyNetworkError(e)) {
        throw Exception(_handleNetworkError(e));
      }
      rethrow;
    }
  }

  // Check if PIN exists
  Future<bool> hasPin() async {
    try {
      if (kDebugMode) {
        print('Checking if PIN exists');
        print('Request URL: $baseUrl/check-pin');
      }

      final response = await http.get(
        Uri.parse('$baseUrl/check-pin'),
        headers: _headers,
      );

      if (kDebugMode) {
        print('Check PIN response status: ${response.statusCode}');
        print('Check PIN response body: ${response.body}');
      }

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['hasPin'] == true || data['data']?['hasPin'] == true;
      } else if (response.statusCode == 404) {
        // PIN doesn't exist
        return false;
      } else if (response.statusCode == 401) {
        clearAuthToken();
        throw Exception('Unauthorized. Please login again.');
      } else {
        // For other errors, throw exception to let caller handle it
        throw Exception(
            'Failed to check PIN status. Status: ${response.statusCode}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Check PIN error: $e');
      }
      if (_isLikelyNetworkError(e)) {
        throw Exception(_handleNetworkError(e));
      }
      // Re-throw the error instead of returning false
      rethrow;
    }
  }

  // Create PIN
  Future<Map<String, dynamic>> createPin(String pin) async {
    try {
      if (kDebugMode) {
        print('Creating PIN');
        print('Request URL: $baseUrl/create-pin');
      }

      // Validate PIN format
      if (pin.length != 4 || !RegExp(r'^\d{4}$').hasMatch(pin)) {
        throw Exception('PIN must be exactly 4 digits');
      }

      final requestBody = {
        'pin': pin,
      };

      if (kDebugMode) {
        print('Request body: ${jsonEncode(requestBody)}');
      }

      final response = await http.post(
        Uri.parse('$baseUrl/create-pin'),
        headers: _headers,
        body: jsonEncode(requestBody),
      );

      if (kDebugMode) {
        print('Create PIN response status: ${response.statusCode}');
        print('Create PIN response body: ${response.body}');
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        return data;
      } else {
        String errorMessage = 'Failed to create PIN';
        if (data['message'] != null) {
          errorMessage = data['message'];
        } else if (data['error'] != null) {
          errorMessage = data['error'];
        } else if (response.statusCode == 400) {
          errorMessage = 'Invalid PIN format';
        } else if (response.statusCode == 401) {
          errorMessage = 'Unauthorized. Please login again.';
          clearAuthToken();
        } else if (response.statusCode == 409) {
          errorMessage = 'PIN already exists';
        }

        throw Exception(errorMessage);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Create PIN error: $e');
      }
      if (_isLikelyNetworkError(e)) {
        throw Exception(_handleNetworkError(e));
      }
      rethrow;
    }
  }

  // Withdrawal Step 1 - Initiate withdrawal and get OTP
  Future<Map<String, dynamic>> withdrawStep1({
    required String amount,
    String? bankCode,
    String? accountNumber,
    String? accountName,
    int? savedBankId,
    String? bvn,
  }) async {
    try {
      if (kDebugMode) {
        print('Initiating withdrawal step 1');
        print('Request URL: $baseUrl/withdraw');
      }

      final requestBody = <String, dynamic>{
        'amount': amount,
      };

      // Add bank details based on whether using saved account or new account
      if (savedBankId != null) {
        requestBody['saved_bank_id'] = savedBankId.toString();
      } else {
        if (bankCode != null) requestBody['bank_code'] = bankCode;
        if (accountNumber != null)
          requestBody['account_number'] = accountNumber;
        if (accountName != null) requestBody['account_name'] = accountName;
      }

      // Add BVN if provided (for withdrawals over 350,000)
      if (bvn != null && bvn.isNotEmpty) {
        requestBody['bvn'] = bvn;
      }

      if (kDebugMode) {
        print('Request body: ${jsonEncode(requestBody)}');
      }

      final response = await http.post(
        Uri.parse('$baseUrl/withdraw'),
        headers: _headers,
        body: jsonEncode(requestBody),
      );

      if (kDebugMode) {
        print('Withdrawal step 1 response status: ${response.statusCode}');
        print('Withdrawal step 1 response body: ${response.body}');
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        return data;
      } else {
        String errorMessage = 'Failed to initiate withdrawal';
        if (data['message'] != null) {
          errorMessage = data['message'];
        } else if (data['error'] != null) {
          errorMessage = data['error'];
        } else if (response.statusCode == 400) {
          errorMessage = 'Invalid withdrawal request';
        } else if (response.statusCode == 401) {
          errorMessage = 'Unauthorized. Please login again.';
          clearAuthToken();
        } else if (response.statusCode == 422) {
          errorMessage = 'Validation error. Please check your input.';
        }

        throw Exception(errorMessage);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Withdrawal step 1 error: $e');
      }
      if (_isLikelyNetworkError(e)) {
        throw Exception(_handleNetworkError(e));
      }
      rethrow;
    }
  }

  // Withdrawal Step 2 - Verify OTP and complete withdrawal
  Future<Map<String, dynamic>> withdrawStep2({
    required String otpCode,
    String? pin,
    String? confirmPin,
  }) async {
    try {
      if (kDebugMode) {
        print('Completing withdrawal step 2');
        print('Request URL: $baseUrl/withdraw/verify-otp');
      }

      final requestBody = <String, dynamic>{
        'otp_code': otpCode,
      };

      // Add PIN fields if provided
      if (pin != null && pin.isNotEmpty) {
        requestBody['pin'] = pin;
      }
      if (confirmPin != null && confirmPin.isNotEmpty) {
        requestBody['confirm_pin'] = confirmPin;
      }

      if (kDebugMode) {
        print('Request body: ${jsonEncode(requestBody)}');
      }

      final response = await http.post(
        Uri.parse('$baseUrl/withdraw/verify-otp'),
        headers: _headers,
        body: jsonEncode(requestBody),
      );

      if (kDebugMode) {
        print('Withdrawal step 2 response status: ${response.statusCode}');
        print('Withdrawal step 2 response body: ${response.body}');
      }

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        return data;
      } else {
        String errorMessage = 'Failed to complete withdrawal';
        if (data['message'] != null) {
          errorMessage = data['message'];
        } else if (data['error'] != null) {
          errorMessage = data['error'];
        } else if (response.statusCode == 400) {
          errorMessage = 'Invalid OTP or PIN';
        } else if (response.statusCode == 401) {
          errorMessage = 'Unauthorized. Please login again.';
          clearAuthToken();
        } else if (response.statusCode == 422) {
          errorMessage = 'Validation error. Please check your input.';
        } else if (response.statusCode == 410) {
          errorMessage = 'OTP has expired. Please try again.';
        }

        throw Exception(errorMessage);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Withdrawal step 2 error: $e');
      }
      if (_isLikelyNetworkError(e)) {
        throw Exception(_handleNetworkError(e));
      }
      rethrow;
    }
  }
}
