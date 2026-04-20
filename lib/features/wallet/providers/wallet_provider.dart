import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../../../core/services/api_service.dart';
import 'dart:async'; // Added for Timer

class WalletProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();

  double _balance = 0.0;
  bool _isLoading = false;
  String? _error;
  DateTime? _lastFetch;

  // Cache duration: 5 minutes (300 seconds)
  static const Duration _cacheDuration = Duration(minutes: 5);

  // Background refresh timer
  Timer? _backgroundRefreshTimer;

  double get balance => _balance;
  bool get isLoading => _isLoading;
  String? get error => _error;
  DateTime? get lastFetch => _lastFetch;

  // Check if cache is expired
  bool get _isCacheExpired {
    if (_lastFetch == null) return true;
    return DateTime.now().difference(_lastFetch!) > _cacheDuration;
  }

  // Check if cache is about to expire (within 1 minute)
  bool get _isCacheAboutToExpire {
    if (_lastFetch == null) return true;
    return DateTime.now().difference(_lastFetch!) >
        _cacheDuration - const Duration(minutes: 1);
  }

  // Set auth token for API calls
  void setAuthToken(String token) {
    _apiService.setAuthToken(token);
  }

  // Start background refresh timer
  void _startBackgroundRefresh() {
    _backgroundRefreshTimer?.cancel();
    _backgroundRefreshTimer =
        Timer.periodic(const Duration(minutes: 1), (timer) {
      if (_isCacheAboutToExpire && !_isLoading) {
        if (kDebugMode) {
          print(
              'WalletProvider: Background refresh triggered - cache about to expire');
        }
        _backgroundRefresh();
      }
    });
  }

  // Background refresh (silent, no loading state)
  Future<void> _backgroundRefresh() async {
    try {
      if (kDebugMode) {
        print('WalletProvider: Performing background refresh...');
      }

      final balance = await _apiService.getWalletBalance();

      if (balance != _balance) {
        if (kDebugMode) {
          print(
              'WalletProvider: Balance updated in background: $_balance -> $balance');
        }
        _balance = balance;
        _lastFetch = DateTime.now();
        notifyListeners();
      } else {
        if (kDebugMode) {
          print('WalletProvider: Background refresh - balance unchanged');
        }
        _lastFetch = DateTime.now(); // Extend cache duration
      }
    } catch (e) {
      if (kDebugMode) {
        print('WalletProvider: Background refresh failed: $e');
      }
      // Don't show error for background refresh
    }
  }

  // Fetch balance with smart caching
  Future<void> fetchBalance(
      {bool forceRefresh = false, String? authToken}) async {
    // If we have cached data and not forcing refresh, return cached data
    if (!forceRefresh && !_isCacheExpired && _lastFetch != null) {
      if (kDebugMode) {
        print(
            'WalletProvider: Returning cached balance: $_balance (cache age: ${DateTime.now().difference(_lastFetch!).inSeconds}s)');
      }
      return;
    }

    // Set auth token if provided
    if (authToken != null) {
      _apiService.setAuthToken(authToken);
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      if (kDebugMode) {
        print('WalletProvider: Fetching balance from API...');
        print('WalletProvider: Current balance before fetch: $_balance');
        print(
            'WalletProvider: Auth token available: ${_apiService.authToken != null}');
        if (_apiService.authToken != null) {
          print(
              'WalletProvider: Auth token preview: ${_apiService.authToken!.substring(0, 20)}...');
        }
      }

      final balance = await _apiService.getWalletBalance();

      if (kDebugMode) {
        print(
            'WalletProvider: Received balance from API: $balance (type: ${balance.runtimeType})');
        print('WalletProvider: Balance is zero: ${balance == 0.0}');
      }

      _balance = balance;
      _lastFetch = DateTime.now();
      _error = null;

      if (kDebugMode) {
        print('WalletProvider: Balance set successfully: $_balance');
        print('WalletProvider: Balance after setting: $_balance');
        print(
            'WalletProvider: Balance type after setting: ${_balance.runtimeType}');
      }

      // Start background refresh timer
      _startBackgroundRefresh();
    } catch (e) {
      _error = e.toString();
      // If wallet not found, set balance to 0 and mark as fetched to prevent repeated calls
      if (e.toString().contains('Wallet not found')) {
        _balance = 0.0;
        _lastFetch = DateTime.now();
        _error = null; // Clear error since this is expected for new users
      } else if (e.toString().contains('API server is returning HTML')) {
        // API server is down - keep existing balance and show error
        _error = 'Server temporarily unavailable. Please try again later.';
        if (kDebugMode) {
          print(
              'WalletProvider: API server is down, keeping existing balance: $_balance');
        }
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Manual refresh (pull-to-refresh) - shows loading state
  Future<void> refreshBalance({String? authToken}) async {
    await fetchBalance(forceRefresh: true, authToken: authToken);
  }

  // Update balance after payment/deposit (without API call)
  void updateBalance(double newBalance) {
    if (kDebugMode) {
      print(
          'WalletProvider: Balance updated locally: $_balance -> $newBalance');
    }
    _balance = newBalance;
    _lastFetch = DateTime.now();
    notifyListeners();

    // Restart background refresh timer
    _startBackgroundRefresh();
  }

  // Force refresh balance (e.g., after a transaction)
  Future<void> forceRefreshBalance({String? authToken}) async {
    await fetchBalance(forceRefresh: true, authToken: authToken);
  }

  // Clear cache (e.g., on logout)
  void clearCache() {
    _balance = 0.0;
    _lastFetch = null;
    _backgroundRefreshTimer?.cancel();
    notifyListeners();
  }

  // Clear balance and force refresh (for debugging)
  void clearBalanceAndForceRefresh() {
    _balance = 0.0;
    _lastFetch = null;
    _backgroundRefreshTimer?.cancel();
    notifyListeners();
  }

  // Force refresh balance with detailed logging (for debugging)
  Future<void> forceRefreshWithLogging({String? authToken}) async {
    if (kDebugMode) {
      print('WalletProvider: Force refresh with logging started');
      print('WalletProvider: Current balance: $_balance');
      print('WalletProvider: Auth token provided: ${authToken != null}');
    }

    // Clear cache and force fresh fetch
    _balance = 0.0;
    _lastFetch = null;
    _backgroundRefreshTimer?.cancel();
    _error = null;
    notifyListeners();

    await fetchBalance(forceRefresh: true, authToken: authToken);

    if (kDebugMode) {
      print('WalletProvider: Force refresh completed. New balance: $_balance');
    }
  }

  // Get cache status for debugging
  Map<String, dynamic> getCacheStatus() {
    if (_lastFetch == null) {
      return {
        'status': 'No cache',
        'balance': _balance,
        'age': null,
        'expired': true,
      };
    }

    final age = DateTime.now().difference(_lastFetch!);
    return {
      'status': 'Active',
      'balance': _balance,
      'age': '${age.inMinutes}m ${age.inSeconds % 60}s',
      'expired': _isCacheExpired,
      'lastFetch': _lastFetch!.toString(),
    };
  }

  @override
  void dispose() {
    _backgroundRefreshTimer?.cancel();
    super.dispose();
  }
}
