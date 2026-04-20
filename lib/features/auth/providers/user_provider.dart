import 'package:flutter/material.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/cache_service.dart';

class UserProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  final CacheService _cacheService = CacheService();

  UserProfile? _userProfile;
  bool _isLoading = false;
  String? _error;

  UserProfile? get userProfile => _userProfile;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // Get user initials for avatar
  String get userInitials {
    if (_userProfile != null) {
      final firstName = _userProfile!.firstName;
      final lastName = _userProfile!.lastName;
      return '${firstName.isNotEmpty ? firstName[0] : ''}${lastName.isNotEmpty ? lastName[0] : ''}';
    }
    return 'U'; // Default if no user data
  }

  // Set auth token for API calls
  void setAuthToken(String token) {
    _apiService.setAuthToken(token);
  }

  // Fetch user profile from API only if cache is expired or forceRefresh is true
  Future<void> fetchUserProfile(
      {bool forceRefresh = false, String? authToken}) async {
    // Check cache first (unless forcing refresh)
    if (!forceRefresh) {
      final cachedProfile = _cacheService.getData(CacheKeys.userProfile);
      if (cachedProfile != null) {
        _userProfile = cachedProfile;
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
      final profile = await _apiService.getUserProfile();
      _userProfile = profile;

      // Cache the profile for 20 minutes
      _cacheService.setData(CacheKeys.userProfile, profile);

      _error = null;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Manual refresh (pull-to-refresh)
  Future<void> refreshUserProfile({String? authToken}) async {
    await fetchUserProfile(forceRefresh: true, authToken: authToken);
  }

  // Update user profile after editing
  void updateUserProfile(UserProfile updatedProfile) {
    _userProfile = updatedProfile;

    // Update cache with new profile
    _cacheService.setData(CacheKeys.userProfile, updatedProfile);

    notifyListeners();
  }

  // Clear cache (e.g., on logout)
  void clearCache() {
    _userProfile = null;
    _cacheService.clearCache(CacheKeys.userProfile);
    notifyListeners();
  }

  // Get cache age for debugging
  Duration? getCacheAge() {
    return _cacheService.getCacheAge(CacheKeys.userProfile);
  }
}
