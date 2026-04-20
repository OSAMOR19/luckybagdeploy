import 'package:flutter/material.dart';
import '../../../core/models/game.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/cache_service.dart';
import 'package:flutter/foundation.dart'; // Added for kDebugMode

class GamesProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  final CacheService _cacheService = CacheService();

  List<Game> _games = [];
  bool _isLoading = false;
  String? _error;

  List<Game> get games {
    // Always include Lucky Bag as the first game
    final luckyBagGame = Game(
      gameType: 'lucky_bag',
      url: '', // No URL needed for frontend game
      banner: 'assets/images/game3.jpg', // Use the SVG image for Lucky Bag
      title: 'Lucky Bag',
      betAmount: 'Multiple games available',
      drawTime: '24/7',
    );

    // Always return Lucky Bag first, followed by real virtual games from API
    return [luckyBagGame, ..._games];
  }

  List<Game> get backendGames => _games; // Original games from backend
  bool get isLoading => _isLoading;
  String? get error => _error;

  List<Game> _luckyBagGames = [];
  List<Game> get luckyBagGames => _luckyBagGames;

  // Set auth token for API calls
  void setAuthToken(String token) {
    _apiService.setAuthToken(token);
  }

  // Fetch LuckyBag games from API (separate from virtual games)
  Future<void> fetchLuckyBagGames(
      {String? authToken, bool forceRefresh = false}) async {
    if (kDebugMode) {
      print('GamesProvider: Starting fetchLuckyBagGames...');
      print(
          'GamesProvider: Auth token provided: ${authToken != null ? "Yes" : "No"}');
    }

    // Check cache first (unless forcing refresh)
    if (!forceRefresh) {
      final cachedGames = _cacheService.getData(CacheKeys.luckyBagGames);
      if (cachedGames != null) {
        _luckyBagGames = List<Game>.from(cachedGames);
        notifyListeners();
        if (kDebugMode) {
          print(
              'GamesProvider: Using cached LuckyBag games (${_luckyBagGames.length} games)');
        }
        return;
      } else {
        // Try to get expired cache as fallback
        final expiredCache =
            _cacheService.getDataEvenIfExpired(CacheKeys.luckyBagGames);
        if (expiredCache != null) {
          _luckyBagGames = List<Game>.from(expiredCache);
          if (kDebugMode) {
            print(
                'GamesProvider: Using EXPIRED cached LuckyBag games as initial data (${_luckyBagGames.length} games)');
          }
          notifyListeners();
          // Continue to fetch fresh data in background
        }
      }
    }

    // Set auth token if provided
    if (authToken != null) {
      _apiService.setAuthToken(authToken);
      if (kDebugMode) {
        print('GamesProvider: Set auth token in API service');
      }
    } else {
      if (kDebugMode) {
        print('GamesProvider: No auth token provided, using existing one');
      }
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      if (kDebugMode) {
        print('GamesProvider: Calling API to get LuckyBag games...');
      }

      final games = await _apiService.getLuckyBagGames();

      if (kDebugMode) {
        print('GamesProvider: Received ${games.length} games from API');
        if (games.isNotEmpty) {
          print(
              'GamesProvider: First game: ${games.first.title} (ID: ${games.first.id})');
        }
      }

      _luckyBagGames = games;

      // Cache the LuckyBag games for 2 HOURS (much longer since they rarely change)
      _cacheService.setData(
        CacheKeys.luckyBagGames,
        games,
        expiration: const Duration(hours: 2),
      );

      if (kDebugMode) {
        print(
            'GamesProvider: Stored ${_luckyBagGames.length} games in _luckyBagGames and cached them for 2 hours');
      }
      _error = null;
    } catch (e) {
      if (kDebugMode) {
        print('GamesProvider: Error fetching LuckyBag games: $e');
      }

      // ALWAYS try to use cached games (even expired) instead of showing error
      // First try fresh cache
      var cachedGames = _cacheService.getData(CacheKeys.luckyBagGames);

      // If no fresh cache, try expired cache
      if (cachedGames == null) {
        cachedGames =
            _cacheService.getDataEvenIfExpired(CacheKeys.luckyBagGames);
        if (kDebugMode && cachedGames != null) {
          print(
              'GamesProvider: Using EXPIRED cached LuckyBag games due to API error');
        }
      }

      if (cachedGames != null) {
        _luckyBagGames = List<Game>.from(cachedGames);
        if (kDebugMode) {
          print(
              'GamesProvider: Using cached LuckyBag games due to API error (${_luckyBagGames.length} games)');
        }
        _error = null; // Don't show error if we have cached data
      } else {
        // Only show error if we have absolutely no cached data
        if (kDebugMode) {
          print(
              'GamesProvider: No cached games available, showing error message');
        }
        if (e.toString().contains('API server is returning HTML')) {
          _error = 'Server temporarily unavailable. Please try again later.';
        } else {
          _error = e.toString();
        }
      }
    } finally {
      _isLoading = false;
      notifyListeners();

      if (kDebugMode) {
        print(
            'GamesProvider: fetchLuckyBagGames completed. Loading: $_isLoading, Error: $_error, Games count: ${_luckyBagGames.length}');
      }
    }
  }

  // Fetch games from API only if cache is expired or forceRefresh is true
  Future<void> fetchGames(
      {bool forceRefresh = false, String? authToken}) async {
    // Check cache first (unless forcing refresh)
    if (!forceRefresh) {
      final cachedGames = _cacheService.getData(CacheKeys.games);
      if (cachedGames != null) {
        _games = List<Game>.from(cachedGames);
        notifyListeners();
        return;
      }
    }

    // Set auth token if provided
    if (authToken != null) {
      _apiService.setAuthToken(authToken);
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final games = await _apiService.getGames();
      _games = games;

      // Cache the games for 20 minutes
      _cacheService.setData(CacheKeys.games, games);

      _error = null;
    } catch (e) {
      // If API fails, clear any cached games and show empty list
      // This ensures only Lucky Bag shows, not fallback games
      _games = [];
      _cacheService.clearCache(CacheKeys.games);
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Manual refresh (pull-to-refresh)
  Future<void> refreshGames({String? authToken}) async {
    await fetchGames(forceRefresh: true, authToken: authToken);
  }

  // Clear LuckyBag games cache and force refresh
  Future<void> clearLuckyBagCacheAndRefresh({String? authToken}) async {
    if (kDebugMode) {
      print('GamesProvider: Clearing LuckyBag cache and forcing refresh...');
    }

    // Clear the cache
    _cacheService.clearCache(CacheKeys.luckyBagGames);
    _luckyBagGames = [];
    notifyListeners();

    // Force refresh
    await fetchLuckyBagGames(authToken: authToken, forceRefresh: true);
  }

  // Get cache age for debugging
  Duration? getCacheAge() {
    return _cacheService.getCacheAge(CacheKeys.games);
  }

  // Initialize Lucky Bag games on app start
  Future<void> initializeLuckyBagGames({String? authToken}) async {
    if (kDebugMode) {
      print('GamesProvider: Initializing Lucky Bag games...');
    }

    // Check if we already have cached games (fresh)
    var cachedGames = _cacheService.getData(CacheKeys.luckyBagGames);
    if (cachedGames != null) {
      _luckyBagGames = List<Game>.from(cachedGames);
      if (kDebugMode) {
        print(
            'GamesProvider: Loaded ${_luckyBagGames.length} Lucky Bag games from FRESH cache');
      }
      notifyListeners();
      return;
    }

    // If no fresh cache, try expired cache as a starting point
    cachedGames = _cacheService.getDataEvenIfExpired(CacheKeys.luckyBagGames);
    if (cachedGames != null) {
      _luckyBagGames = List<Game>.from(cachedGames);
      if (kDebugMode) {
        print(
            'GamesProvider: Loaded ${_luckyBagGames.length} Lucky Bag games from EXPIRED cache (will refresh in background)');
      }
      notifyListeners();

      // Fetch fresh data in background
      fetchLuckyBagGames(authToken: authToken, forceRefresh: true);
      return;
    }

    // If no cache at all, fetch from API
    if (kDebugMode) {
      print('GamesProvider: No cached games found, fetching from API...');
    }
    await fetchLuckyBagGames(authToken: authToken);
  }
}
