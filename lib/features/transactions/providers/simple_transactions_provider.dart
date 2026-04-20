import 'package:flutter/material.dart';
import '../../../core/services/api_service.dart';
import '../../../core/models/transaction_simple.dart';
import 'package:flutter/foundation.dart';

class SimpleTransactionsProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();

  List<SimpleTransaction> _transactions = [];
  bool _isLoading = false;
  String? _error;
  DateTime? _lastFetch;
  int _currentPage = 1;
  int _lastPage = 1;
  int _total = 0;

  List<SimpleTransaction> get transactions => _transactions;
  bool get isLoading => _isLoading;
  String? get error => _error;
  DateTime? get lastFetch => _lastFetch;
  int get currentPage => _currentPage;
  int get lastPage => _lastPage;
  int get total => _total;
  bool get hasMorePages => _currentPage < _lastPage;

  // Set auth token for API calls
  void setAuthToken(String token) {
    _apiService.setAuthToken(token);
  }

  // Fetch transactions from API with caching
  Future<void> fetchTransactions({
    bool forceRefresh = false,
    String? authToken,
    int page = 1,
    int limit = 10,
  }) async {
    if (kDebugMode) {
      print('🚨 === SIMPLE TRANSACTIONS PROVIDER ===');
      print('📊 Force refresh: $forceRefresh');
      print('🔑 Auth token provided: ${authToken != null}');
      print('📄 Page: $page, Limit: $limit');
    }

    // If it's page 1 and we have cached data and not forcing refresh, return early
    if (page == 1 &&
        _lastFetch != null &&
        !forceRefresh &&
        _transactions.isNotEmpty) {
      if (kDebugMode) {
        print('✅ Using cached transactions, skipping API call');
      }
      return;
    }

    // Set auth token if provided
    if (authToken != null) {
      _apiService.setAuthToken(authToken);
      if (kDebugMode) {
        print('✅ Auth token set for transactions API call');
      }
    } else {
      if (kDebugMode) {
        print('⚠️ No auth token provided for transactions API call');
      }
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      if (kDebugMode) {
        print('🔄 Fetching transactions from API...');
      }

      final response =
          await _apiService.getTransactionsSimple(page: page, limit: limit);

      if (kDebugMode) {
        print(
            '✅ API response received: ${response.transactions.length} transactions');
        print('📊 Total items: ${response.total}');
        print('📄 Current page: ${response.currentPage}');
        print('📚 Last page: ${response.lastPage}');
      }

      if (page == 1) {
        // Replace transactions for first page
        _transactions = response.transactions;
      } else {
        // Append transactions for subsequent pages
        _transactions.addAll(response.transactions);
      }

      _currentPage = response.currentPage;
      _lastPage = response.lastPage;
      _total = response.total;
      _lastFetch = DateTime.now();
      _error = null;

      if (kDebugMode) {
        print(
            '🎉 Transactions loaded successfully. Total: ${_transactions.length}');
        for (int i = 0; i < _transactions.length; i++) {
          print(
              '  ${i + 1}. ${_transactions[i].description} - ₦${_transactions[i].amount}');
        }
      }
    } catch (e) {
      _error = e.toString();
      if (kDebugMode) {
        print('❌ Error fetching transactions: $e');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Load more transactions (pagination)
  Future<void> loadMoreTransactions({String? authToken, int limit = 10}) async {
    if (_isLoading || !hasMorePages) return;

    await fetchTransactions(
      authToken: authToken,
      page: _currentPage + 1,
      limit: limit,
    );
  }

  // Refresh transactions (pull-to-refresh)
  Future<void> refreshTransactions({String? authToken, int limit = 10}) async {
    await fetchTransactions(
      forceRefresh: true,
      authToken: authToken,
      page: 1,
      limit: limit,
    );
  }

  // Get recent transactions (first 5 for home screen)
  List<SimpleTransaction> get recentTransactions {
    return _transactions.take(5).toList();
  }

  // Add a new transaction (e.g., after a successful deposit/withdrawal)
  void addTransaction(SimpleTransaction transaction) {
    _transactions.insert(0, transaction);
    _total++;
    notifyListeners();
  }

  // Clear cache (e.g., on logout)
  void clearCache() {
    _transactions.clear();
    _lastFetch = null;
    _currentPage = 1;
    _lastPage = 1;
    _total = 0;
    _error = null;
    notifyListeners();
  }

  // Filter transactions by type
  List<SimpleTransaction> getTransactionsByType(String type) {
    if (type.toLowerCase() == 'all') {
      return _transactions;
    }
    return _transactions
        .where((transaction) =>
            transaction.type.toLowerCase() == type.toLowerCase())
        .toList();
  }

  // Get transactions for a specific date range
  List<SimpleTransaction> getTransactionsByDateRange(
      DateTime start, DateTime end) {
    return _transactions
        .where((transaction) =>
            transaction.createdAt.isAfter(start) &&
            transaction.createdAt.isBefore(end))
        .toList();
  }
}




