import 'package:flutter/foundation.dart';

// Cache item structure
class _CacheItem {
  final dynamic data;
  final DateTime timestamp;
  final Duration? customExpiration;

  _CacheItem(this.data, this.timestamp, {this.customExpiration});

  bool get isExpired {
    final expiration = customExpiration ?? const Duration(minutes: 20);
    return DateTime.now().difference(timestamp) > expiration;
  }
}

class CacheService {
  static final CacheService _instance = CacheService._internal();
  factory CacheService() => _instance;
  CacheService._internal();

  // Cache storage with expiration
  final Map<String, _CacheItem> _cache = {};

  // Set cache data with optional custom expiration
  void setData(String key, dynamic data, {Duration? expiration}) {
    if (kDebugMode) {
      print('CacheService: Setting cache for key: $key');
      if (expiration != null) {
        print(
            'CacheService: Custom expiration: ${expiration.inMinutes} minutes');
      }
    }
    _cache[key] =
        _CacheItem(data, DateTime.now(), customExpiration: expiration);
  }

  // Get cached data if not expired
  dynamic getData(String key) {
    final item = _cache[key];
    if (item == null) {
      if (kDebugMode) {
        print('CacheService: No cache found for key: $key');
      }
      return null;
    }

    if (item.isExpired) {
      if (kDebugMode) {
        print('CacheService: Cache expired for key: $key');
      }
      _cache.remove(key);
      return null;
    }

    if (kDebugMode) {
      print('CacheService: Returning cached data for key: $key');
    }
    return item.data;
  }

  // Get cached data even if expired (for fallback scenarios)
  dynamic getDataEvenIfExpired(String key) {
    final item = _cache[key];
    if (item == null) {
      if (kDebugMode) {
        print('CacheService: No cache found for key: $key');
      }
      return null;
    }

    if (kDebugMode) {
      if (item.isExpired) {
        print(
            'CacheService: Returning EXPIRED cached data for key: $key (fallback)');
      } else {
        print('CacheService: Returning cached data for key: $key');
      }
    }
    return item.data;
  }

  // Check if data exists and is not expired
  bool hasCache(String key) {
    final item = _cache[key];
    return item != null && !item.isExpired;
  }

  // Get cache age for debugging
  Duration? getCacheAge(String key) {
    final item = _cache[key];
    if (item == null) return null;
    return DateTime.now().difference(item.timestamp);
  }

  // Clear specific cache
  void clearCache(String key) {
    if (kDebugMode) {
      print('CacheService: Clearing cache for key: $key');
    }
    _cache.remove(key);
  }

  // Clear all cache
  void clearAllCache() {
    if (kDebugMode) {
      print('CacheService: Clearing all cache');
    }
    _cache.clear();
  }

  // Get cache statistics
  Map<String, dynamic> getCacheStats() {
    final validEntries =
        _cache.entries.where((entry) => !entry.value.isExpired).length;
    final expiredEntries =
        _cache.entries.where((entry) => entry.value.isExpired).length;

    return {
      'total_entries': _cache.length,
      'valid_entries': validEntries,
      'expired_entries': expiredEntries,
      'cache_keys': _cache.keys.toList(),
    };
  }

  // Clean up expired entries
  void cleanupExpiredCache() {
    final expiredKeys = _cache.entries
        .where((entry) => entry.value.isExpired)
        .map((entry) => entry.key)
        .toList();

    for (final key in expiredKeys) {
      _cache.remove(key);
    }

    if (kDebugMode && expiredKeys.isNotEmpty) {
      print(
          'CacheService: Cleaned up ${expiredKeys.length} expired cache entries');
    }
  }

  // Clear cache for keys that match a pattern
  void clearCacheByPattern(String pattern) {
    final keysToRemove =
        _cache.keys.where((key) => key.contains(pattern)).toList();

    for (final key in keysToRemove) {
      _cache.remove(key);
    }

    if (kDebugMode && keysToRemove.isNotEmpty) {
      print(
          'CacheService: Cleared ${keysToRemove.length} cache entries matching pattern: $pattern');
    }
  }

  // Get cache hit rate (for debugging)
  double getCacheHitRate() {
    if (_cache.isEmpty) return 0.0;

    final totalRequests = _cache.values.fold<int>(0, (sum, item) => sum + 1);
    final validRequests = _cache.values.where((item) => !item.isExpired).length;

    return totalRequests > 0 ? validRequests / totalRequests : 0.0;
  }
}

// Cache keys for different types of data
class CacheKeys {
  static const String walletBalance = 'wallet_balance';
  static const String userProfile = 'user_profile';
  static const String games = 'games';
  static const String luckyBagGames = 'lucky_bag_games';
  static const String purchasedTickets = 'purchased_tickets';
  static const String winners = 'winners';
  static const String tickets = 'tickets';
  static const String transactions = 'transactions';
  static const String banks = 'banks';
  static const String savedAccounts = 'saved_accounts';
}
