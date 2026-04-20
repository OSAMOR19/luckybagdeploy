import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import '../../../core/models/winner.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/cache_service.dart';
import '../../auth/providers/auth_provider.dart';

class WinnersProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  final CacheService _cacheService = CacheService();

  List<Winner> _winners = [];
  bool _isLoading = false;
  String? _error;

  List<Winner> get winners => _winners;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // Fetch winners from API only if cache is expired or forceRefresh is true
  Future<void> fetchWinners(
      {bool forceRefresh = false, String? authToken}) async {
    // Check cache first (unless forcing refresh)
    if (!forceRefresh) {
      final cachedWinners = _cacheService.getData(CacheKeys.winners);
      if (cachedWinners != null) {
        _winners = List<Winner>.from(cachedWinners);
        notifyListeners();
        return;
      }
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      if (kDebugMode) {
        print('WinnersProvider: Starting to fetch winners...');
      }

      // Set auth token if provided
      if (authToken != null) {
        _apiService.setAuthToken(authToken);
        if (kDebugMode) {
          print('WinnersProvider: Auth token set');
        }
      } else {
        if (kDebugMode) {
          print('WinnersProvider: No auth token provided');
        }
        throw Exception('Authentication token is missing. Please login first.');
      }

      final winners = await _apiService.getWinners();
      _winners = winners;

      if (kDebugMode) {
        print('WinnersProvider: Received ${winners.length} winners from API');
        if (winners.isNotEmpty) {
          print(
              'WinnersProvider: First winner: ${winners.first.username} - ${winners.first.amountWon}');
        }
      }

      // Cache the winners for 20 minutes
      _cacheService.setData(CacheKeys.winners, winners);

      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Manual refresh
  Future<void> refreshWinners({String? authToken}) async {
    await fetchWinners(forceRefresh: true, authToken: authToken);
  }

  void clearCache() {
    _winners = [];
    _cacheService.clearCache(CacheKeys.winners);
    notifyListeners();
  }

  // Get cache age for debugging
  Duration? getCacheAge() {
    return _cacheService.getCacheAge(CacheKeys.winners);
  }
}
