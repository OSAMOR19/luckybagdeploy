import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../../../core/models/game.dart';
import '../../../core/models/ticket.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/cache_service.dart';

class TicketsProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  final CacheService _cacheService = CacheService();

  List<Game> _allGames = [];
  List<Game> _currentGames = [];
  List<Game> _pastGames = [];
  List<Ticket> _purchasedTickets = [];
  bool _isLoading = false;
  String? _error;

  // Ticket creation state
  bool _isCreatingTicket = false;
  String? _createTicketError;

  List<Game> get allGames => _allGames;
  List<Game> get currentGames => _currentGames;
  List<Game> get pastGames => _pastGames;
  List<Ticket> get purchasedTickets => _purchasedTickets;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isCreatingTicket => _isCreatingTicket;
  String? get createTicketError => _createTicketError;

  // Fetch tickets/games from API
  Future<void> fetchTickets(
      {bool forceRefresh = false, String? authToken}) async {
    // Check cache first (unless forcing refresh)
    if (!forceRefresh) {
      final cachedGames = _cacheService.getData(CacheKeys.games);
      if (cachedGames != null) {
        _allGames = List<Game>.from(cachedGames);
        _categorizeGames();
        notifyListeners();
        return;
      }
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      if (kDebugMode) {
        print('TicketsProvider: Starting to fetch tickets...');
      }

      // Set auth token if provided
      if (authToken != null) {
        _apiService.setAuthToken(authToken);
        if (kDebugMode) {
          print('TicketsProvider: Auth token set');
        }
      } else {
        if (kDebugMode) {
          print('TicketsProvider: No auth token provided');
        }
        throw Exception('Authentication token is missing. Please login first.');
      }

      final games = await _apiService.getTickets();
      _allGames = games;

      if (kDebugMode) {
        print('TicketsProvider: Received ${games.length} games from API');
        if (games.isNotEmpty) {
          print('TicketsProvider: First game: ${games.first.name}');
        }
      }

      // Categorize games into current and past
      _categorizeGames();

      // Cache the games for 20 minutes
      _cacheService.setData(CacheKeys.games, games);

      _error = null;
    } catch (e) {
      _error = e.toString();
      if (kDebugMode) {
        print('TicketsProvider: Error fetching tickets: $e');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Categorize games into current and past based on draw_time
  void _categorizeGames() {
    final now = DateTime.now();

    _currentGames = _allGames.where((game) {
      final drawTime = DateTime.tryParse(game.drawTime ?? '') ?? DateTime.now();
      return drawTime.isAfter(now);
    }).toList();

    _pastGames = _allGames.where((game) {
      final drawTime = DateTime.tryParse(game.drawTime ?? '') ?? DateTime.now();
      return drawTime.isBefore(now) || drawTime.isAtSameMomentAs(now);
    }).toList();

    if (kDebugMode) {
      print(
          'TicketsProvider: Categorized games - Current: ${_currentGames.length}, Past: ${_pastGames.length}');
    }
  }

  // Manual refresh
  Future<void> refreshTickets({String? authToken}) async {
    await fetchTickets(forceRefresh: true, authToken: authToken);
  }

  void clearCache() {
    _allGames = [];
    _currentGames = [];
    _pastGames = [];
    _cacheService.clearCache(CacheKeys.games);
    notifyListeners();
  }

  // Get cache age for debugging
  Duration? getCacheAge() {
    return _cacheService.getCacheAge(CacheKeys.games);
  }

  // Set auth token
  void setAuthToken(String token) {
    _apiService.setAuthToken(token);
  }

  // Clear errors
  void clearErrors() {
    _createTicketError = null;
    _error = null;
    notifyListeners();
  }

  // Create ticket
  Future<Ticket?> createTicket({
    required String gameName,
    required double amount,
    required int ticketCount,
  }) async {
    _isCreatingTicket = true;
    _createTicketError = null;
    notifyListeners();

    try {
      final result = await _apiService.createTicket(
        gameName: gameName,
        amount: amount,
        ticketCount: ticketCount,
      );

      _isCreatingTicket = false;
      notifyListeners();
      return result;
    } catch (e) {
      _isCreatingTicket = false;
      _createTicketError = e.toString();
      notifyListeners();
      return null;
    }
  }

  // Fetch user's purchased tickets
  Future<void> fetchPurchasedTickets(
      {bool forceRefresh = false, String? authToken}) async {
    // Check cache first (unless forcing refresh)
    if (!forceRefresh) {
      final cachedTickets = _cacheService.getData(CacheKeys.purchasedTickets);
      if (cachedTickets != null) {
        _purchasedTickets = List<Ticket>.from(cachedTickets);
        notifyListeners();
        return;
      }
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      if (kDebugMode) {
        print('TicketsProvider: Starting to fetch purchased tickets...');
      }

      // Set auth token if provided
      if (authToken != null) {
        _apiService.setAuthToken(authToken);
        if (kDebugMode) {
          print('TicketsProvider: Auth token set');
        }
      } else {
        if (kDebugMode) {
          print('TicketsProvider: No auth token provided');
        }
        throw Exception('Authentication token is missing. Please login first.');
      }

      final ticketResponse = await _apiService.getUserTickets();
      _purchasedTickets = ticketResponse.tickets;

      if (kDebugMode) {
        print(
            'TicketsProvider: Received ${_purchasedTickets.length} purchased tickets from API');
        if (_purchasedTickets.isNotEmpty) {
          print(
              'TicketsProvider: First ticket: ${_purchasedTickets.first.gameName}');
        }
      }

      // Cache the tickets for 10 minutes
      _cacheService.setData(CacheKeys.purchasedTickets, _purchasedTickets);

      _error = null;
    } catch (e) {
      _error = e.toString();
      if (kDebugMode) {
        print('TicketsProvider: Error fetching purchased tickets: $e');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Refresh purchased tickets
  Future<void> refreshPurchasedTickets({String? authToken}) async {
    return fetchPurchasedTickets(forceRefresh: true, authToken: authToken);
  }
}
