import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/models/game.dart'; // Import Game model
import '../../../core/services/api_service.dart';
import '../../../core/services/cache_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../../profile/widgets/profile_modal.dart';
import '../../notifications/screens/notifications_screen.dart';
import '../../games/providers/games_provider.dart';
import '../../wallet/providers/wallet_provider.dart';
import '../../auth/providers/user_provider.dart';
import '../../transactions/providers/transactions_provider.dart';

class HomeScreen extends StatefulWidget {
  final bool showBottomNav;

  const HomeScreen({
    Key? key,
    this.showBottomNav = true,
  }) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _obscureBalance = false;
  int _selectedIndex = 0;
  UserProfile? _userProfile;
  bool _isLoading = true;
  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadUserProfile();
    final gamesProvider = Provider.of<GamesProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final transactionsProvider =
        Provider.of<TransactionsProvider>(context, listen: false);

    if (gamesProvider.games.length <= 1 && !gamesProvider.isLoading) {
      gamesProvider.fetchGames(authToken: authProvider.token);
    }

    // Fetch wallet balance with smart caching
    final walletProvider = Provider.of<WalletProvider>(context, listen: false);
    if (!walletProvider.isLoading) {
      // Use smart caching - only fetch if cache is expired
      walletProvider.fetchBalance(authToken: authProvider.token);
    }

    if (userProvider.userProfile == null && !userProvider.isLoading) {
      userProvider.fetchUserProfile(authToken: authProvider.token);
    }

    // Fetch transactions with error handling
    if (transactionsProvider.transactions.isEmpty &&
        !transactionsProvider.isLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        transactionsProvider.fetchTransactions(
            authToken: authProvider.token, limit: 5);
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Don't automatically refresh balance when dependencies change
    // This prevents unnecessary API calls
  }

  // Method to load games from API
  Future<void> _loadGames() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.token != null) {
        _apiService.setAuthToken(authProvider.token!);
      }

      final games = await _apiService.getGames();
      setState(() {
        // _games = games; // Removed
        // _gamesLoading = false; // Removed
        // _gamesError = null; // Removed
      });
    } catch (e) {
      setState(() {
        // _gamesError = e.toString(); // Removed
        // _gamesLoading = false; // Removed
      });
      // Don't show a snackbar here to avoid disrupting the user experience
    }
  }

  Future<void> _loadUserProfile() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (!authProvider.isLoggedIn) {
        setState(() {
          _isLoading = false;
        });
        return;
      }

      // Make sure the API service has the token
      if (authProvider.token != null) {
        _apiService.setAuthToken(authProvider.token!);
      }

      final profile = await _apiService.getUserProfile();
      setState(() {
        _userProfile = profile;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Refresh wallet balance (public method for external calls)
  Future<void> refreshWalletBalance() async {
    final walletProvider = Provider.of<WalletProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    if (kDebugMode) {
      print('HomeScreen: Refreshing wallet balance...');
      final cacheStatus = walletProvider.getCacheStatus();
      print('HomeScreen: Cache status before refresh: $cacheStatus');
    }

    // Fetch fresh balance (will use cache if available, or fetch if expired)
    await walletProvider.fetchBalance(authToken: authProvider.token);

    if (kDebugMode) {
      print(
          'HomeScreen: Balance refresh completed. New balance: ${walletProvider.balance}');
      final cacheStatus = walletProvider.getCacheStatus();
      print('HomeScreen: Cache status after refresh: $cacheStatus');
    }
  }

  // Get user initials for avatar
  String get _userInitials {
    if (_userProfile != null) {
      final firstName = _userProfile!.firstName;
      final lastName = _userProfile!.lastName;
      return '${firstName.isNotEmpty ? firstName[0] : ''}${lastName.isNotEmpty ? lastName[0] : ''}';
    }
    return '';
  }

  // Show cache information (debug only)
  void _showCacheInfo() {
    final cacheService = CacheService();
    final stats = cacheService.getCacheStats();
    final hitRate = cacheService.getCacheHitRate();

    final walletProvider = Provider.of<WalletProvider>(context, listen: false);
    final walletCacheStatus = walletProvider.getCacheStatus();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text(
          'Cache Information',
          style: TextStyle(color: Colors.black87),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('General Cache:',
                style: TextStyle(
                    fontWeight: FontWeight.bold, color: Colors.black87)),
            Text('Total entries: ${stats['total_entries']}',
                style: const TextStyle(color: Colors.black87)),
            Text('Cache hit rate: ${(hitRate * 100).toStringAsFixed(1)}%',
                style: const TextStyle(color: Colors.black87)),
            const SizedBox(height: 8),
            const Text('Cache keys:',
                style: TextStyle(
                    fontWeight: FontWeight.bold, color: Colors.black87)),
            ...stats['cache_keys'].map((key) =>
                Text('• $key', style: const TextStyle(color: Colors.black87))),
            const SizedBox(height: 16),
            const Text('Wallet Cache:',
                style: TextStyle(
                    fontWeight: FontWeight.bold, color: Colors.black87)),
            Text('Status: ${walletCacheStatus['status']}',
                style: const TextStyle(color: Colors.black87)),
            Text('Balance: ₦${walletCacheStatus['balance']}',
                style: const TextStyle(color: Colors.black87)),
            Text('Age: ${walletCacheStatus['age'] ?? 'N/A'}',
                style: const TextStyle(color: Colors.black87)),
            if (walletCacheStatus['lastFetch'] != null)
              Text('Last fetch: ${walletCacheStatus['lastFetch']}',
                  style: const TextStyle(color: Colors.black87)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          TextButton(
            onPressed: () {
              cacheService.clearAllCache();
              walletProvider.clearCache();
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Cache cleared')),
              );
            },
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // Play a virtual game
  Future<void> playGame(String gameType) async {
    // Handle Lucky Bag game differently
    if (gameType == 'lucky_bag') {
      Navigator.pushNamed(context, AppRoutes.luckyBagGames);
      return;
    }

    // Ensure the API service has the auth token
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.token != null) {
      _apiService.setAuthToken(authProvider.token!);
    }

    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                const Text(
                  'Loading game...',
                  style: TextStyle(
                    color: Colors.black87,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    try {
      // Call the API to get the game URL
      final gameUrl = await _apiService.playVirtualGame(gameType);

      // Close the loading dialog
      if (mounted) Navigator.of(context).pop();

      // Navigate to the WebView screen with the game URL
      if (mounted) {
        Navigator.pushNamed(
          context,
          AppRoutes.gameWebView,
          arguments: {
            'gameUrl': gameUrl,
            'gameTitle': gameType,
          },
        );
      }
    } catch (e) {
      // Close the loading dialog
      if (mounted) Navigator.of(context).pop();

      // Show error message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error playing game: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final gamesProvider = Provider.of<GamesProvider>(context);
    final walletProvider = Provider.of<WalletProvider>(context);
    final userProvider = Provider.of<UserProvider>(context);
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            GestureDetector(
              onTap: () {
                // Navigate to profile screen with back button
                Navigator.pushNamed(context, '/profile');
              },
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  userProvider.userInitials,
                  style: const TextStyle(
                    color: Colors.blue,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            const Spacer(),
            const Text(
              'Home',
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
                fontSize: 24,
              ),
            ),
            const Spacer(),
            Row(
              children: [
                // Debug button for cache info (only in debug mode)
                if (kDebugMode)
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.blue.shade200),
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.info_outline,
                          color: Colors.blue, size: 20),
                      onPressed: () {
                        _showCacheInfo();
                      },
                    ),
                  ),
                const SizedBox(width: 8),
                Stack(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.notifications_outlined,
                            color: Colors.black, size: 22),
                        onPressed: () {
                          // Show notifications screen
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const NotificationsScreen(),
                            ),
                          );
                        },
                      ),
                    ),
                    Positioned(
                      right: 10,
                      top: 10,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(
                          color: Colors.amber,
                          shape: BoxShape.circle,
                        ),
                        constraints:
                            const BoxConstraints(minWidth: 16, minHeight: 16),
                        child: const Text(
                          '3',
                          style: TextStyle(
                              fontSize: 10,
                              color: Colors.white,
                              fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          final authProvider =
              Provider.of<AuthProvider>(context, listen: false);
          await walletProvider.refreshBalance(authToken: authProvider.token);
          await gamesProvider.refreshGames(authToken: authProvider.token);
        },
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Games section
                const SizedBox(height: 16),
                const Text(
                  'Games',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 17),
                // Games section with API data
                (gamesProvider.games.length <= 1 && gamesProvider.isLoading)
                    ? const SizedBox(
                        height: 80,
                        child: Center(child: CircularProgressIndicator()),
                      )
                    : gamesProvider.error != null
                        ? SizedBox(
                            height: 80,
                            child: Center(
                              child: Text(
                                'Error loading games',
                                style: TextStyle(color: Colors.red[700]),
                              ),
                            ),
                          )
                        : gamesProvider.games.isEmpty
                            ? const SizedBox(
                                height: 80,
                                child:
                                    Center(child: Text('No games available')),
                              )
                            : SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: gamesProvider.games.map((game) {
                                    return Padding(
                                      padding: const EdgeInsets.only(right: 12),
                                      child: _buildGameCard(game),
                                    );
                                  }).toList(),
                                ),
                              ),

                // Balance section
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFD0D5DD)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.05),
                        spreadRadius: 1,
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'BALANCE',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Colors.black54,
                              letterSpacing: 1.0,
                            ),
                          ),
                          Row(
                            children: [
                              // Refresh button
                              IconButton(
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                icon: walletProvider.isLoading
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                  Colors.green),
                                        ),
                                      )
                                    : const Icon(
                                        Icons.refresh,
                                        size: 20,
                                        color: Colors.green,
                                      ),
                                onPressed: walletProvider.isLoading
                                    ? null
                                    : () {
                                        refreshWalletBalance();
                                      },
                              ),
                              // Visibility toggle
                              IconButton(
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                icon: Icon(
                                  _obscureBalance
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                  size: 24,
                                  color: Colors.blue,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _obscureBalance = !_obscureBalance;
                                  });
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      walletProvider.isLoading
                          ? const SizedBox(
                              height: 36,
                              child: Center(
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.blue),
                                  ),
                                ),
                              ),
                            )
                          : Text(
                              _obscureBalance
                                  ? '₦*******'
                                  : '₦${walletProvider.balance.toStringAsFixed(2).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},')}',
                              style: const TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                      const SizedBox(height: 16),
                      // Debug info - show cache status
                      if (kDebugMode)
                        Builder(
                          builder: (context) {
                            final cacheStatus = walletProvider.getCacheStatus();
                            return Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Cache: ${cacheStatus['age'] ?? 'N/A'}',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.arrow_upward_rounded,
                                  size: 20,
                                  weight: 700, // Makes the icon bolder
                                ),
                              ),
                              label: const Text(
                                'Withdraw',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.black87,
                                side: BorderSide(color: Colors.grey.shade300),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                              ),
                              onPressed: () async {
                                final result = await Navigator.pushNamed(
                                    context, AppRoutes.withdraw);
                                // Refresh balance if withdrawal was successful
                                if (result == true) {
                                  final authProvider =
                                      Provider.of<AuthProvider>(context,
                                          listen: false);
                                  await walletProvider.refreshBalance(
                                      authToken: authProvider.token);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.arrow_downward_rounded,
                                  size: 20,
                                  weight: 700, // Makes the icon bolder
                                ),
                              ),
                              label: const Text(
                                'Deposit',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.black87,
                                side: BorderSide(color: Colors.grey.shade300),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                              ),
                              onPressed: () async {
                                final result = await Navigator.pushNamed(
                                    context, AppRoutes.deposit);
                                // Refresh balance if deposit was successful
                                if (result == true) {
                                  final authProvider =
                                      Provider.of<AuthProvider>(context,
                                          listen: false);
                                  await walletProvider.refreshBalance(
                                      authToken: authProvider.token);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Quick Action section
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'LuckyBag Games',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    // Scroll hint
                    Row(
                      children: [
                        Text(
                          'Swipe',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.arrow_forward_ios,
                          size: 12,
                          color: Colors.grey.shade600,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 17),
                // Horizontal scrollable quick actions
                Column(
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      physics:
                          const BouncingScrollPhysics(), // Better scroll physics
                      child: IntrinsicWidth(
                        // Ensures proper width calculation
                        child: Row(
                          children: [
                            _buildQuickActionItem(
                                'Japa', 'assets/icons/japaicon.svg'),
                            SizedBox(
                                width:
                                    _getQuickActionSpacing()), // Responsive spacing
                            _buildQuickActionItem(
                                'Oshofri', 'assets/icons/oshofriicon.svg'),
                            SizedBox(
                                width:
                                    _getQuickActionSpacing()), // Responsive spacing
                            _buildQuickActionItem(
                                'Big Bag', 'assets/icons/bigbagicon.svg'),
                            SizedBox(
                                width:
                                    _getQuickActionSpacing()), // Responsive spacing
                            _buildQuickActionItem(
                                'Mega Flex', 'assets/icons/megaflexicon.svg'),
                            SizedBox(
                                width:
                                    _getQuickActionSpacing()), // Extra spacing at the end
                          ],
                        ),
                      ),
                    ),
                    // Scroll indicator
                    const SizedBox(height: 8),
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ],
                ),

                // Transactions and Winners tabs
                const SizedBox(height: 24),
                Column(
                  children: [
                    // Recent Transactions Header
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Recent Transactions',
                            style: TextStyle(
                              fontSize: 18,
                              // fontWeight: FontWeight.bold,
                              color: Color(0xFF0059E6),
                            ),
                          ),
                          GestureDetector(
                            onTap: () {
                              Navigator.pushNamed(context, '/transactions');
                            },
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0059E6),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Icon(
                                Icons.arrow_forward,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 19),
                    // Recent Transactions List
                    Consumer<TransactionsProvider>(
                      builder: (context, transactionsProvider, child) {
                        if (transactionsProvider.isLoading &&
                            transactionsProvider.transactions.isEmpty) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(20.0),
                              child: CircularProgressIndicator(),
                            ),
                          );
                        }

                        if (transactionsProvider.error != null &&
                            transactionsProvider.transactions.isEmpty) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(20.0),
                              child: Column(
                                children: [
                                  Icon(Icons.error_outline,
                                      color: Colors.grey, size: 48),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Failed to load transactions',
                                    style: TextStyle(color: Colors.grey[600]),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }

                        final recentTransactions =
                            transactionsProvider.recentTransactions;

                        if (recentTransactions.isEmpty) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(20.0),
                              child: Column(
                                children: [
                                  Icon(Icons.receipt_long,
                                      color: Colors.grey, size: 48),
                                  const SizedBox(height: 8),
                                  Text(
                                    'No transactions yet',
                                    style: TextStyle(color: Colors.grey[600]),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }

                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Column(
                            children: recentTransactions.map((transaction) {
                              return Column(
                                children: [
                                  _buildTransactionItem(
                                    transaction.type,
                                    transaction.description,
                                    transaction.formattedTime,
                                    transaction.iconPath,
                                    transaction.iconColor,
                                  ),
                                  if (transaction != recentTransactions.last)
                                    const SizedBox(height: 8),
                                ],
                              );
                            }).toList(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: widget.showBottomNav
          ? Container(
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.2),
                    spreadRadius: 1,
                    blurRadius: 5,
                    offset: const Offset(0, -1),
                  ),
                ],
              ),
              child: BottomNavigationBar(
                currentIndex: _selectedIndex,
                type: BottomNavigationBarType.fixed,
                selectedItemColor: const Color(0xFF0059E6),
                unselectedItemColor: Colors.grey,
                backgroundColor: Colors.white,
                elevation: 0,
                selectedFontSize: 12,
                unselectedFontSize: 12,
                showSelectedLabels: true,
                showUnselectedLabels: true,
                onTap: (index) {
                  setState(() {
                    _selectedIndex = index;
                  });
                  if (index == 1) {
                    Navigator.pushReplacementNamed(context, '/games');
                  } else if (index == 2) {
                    Navigator.pushReplacementNamed(context, '/results');
                  }
                },
                items: [
                  BottomNavigationBarItem(
                    icon: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      child: SvgPicture.asset(
                        'assets/icons/homeicon.svg',
                        width: 24,
                        height: 24,
                        colorFilter: ColorFilter.mode(
                          _selectedIndex == 0
                              ? const Color(0xFF0059E6)
                              : Colors.grey,
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                    label: 'Home',
                  ),
                  BottomNavigationBarItem(
                    icon: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      child: SvgPicture.asset(
                        'assets/icons/gameicon.svg',
                        width: 24,
                        height: 24,
                        colorFilter: ColorFilter.mode(
                          _selectedIndex == 1
                              ? const Color(0xFF0059E6)
                              : Colors.grey,
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                    label: 'Games',
                  ),
                  BottomNavigationBarItem(
                    icon: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      child: SvgPicture.asset(
                        'assets/icons/resultsicon.svg',
                        width: 24,
                        height: 24,
                        colorFilter: ColorFilter.mode(
                          _selectedIndex == 2
                              ? const Color(0xFF0059E6)
                              : Colors.grey,
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                    label: 'Results',
                  ),
                ],
              ),
            )
          : null,
    );
  }

  // Helper method to build game card from Game object
  Widget _buildGameCard(Game game) {
    final String title = game.title ?? game.gameType;
    final String imagePath = game.banner;

    return GestureDetector(
      onTap: () {
        // Play the game directly
        playGame(game.gameType);
      },
      child: Container(
        width: 150,
        height: 80,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Game image
              _buildGameImage(imagePath, title),

              // Gradient overlay for better text visibility
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withOpacity(0.7),
                      ],
                      stops: const [0.6, 1.0],
                    ),
                  ),
                ),
              ),

              // Game title overlay
              Positioned(
                bottom: 8,
                left: 8,
                right: 8,
                child: Text(
                  title.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    shadows: [
                      Shadow(
                        blurRadius: 2.0,
                        color: Colors.black,
                        offset: Offset(1.0, 1.0),
                      ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Helper method to build game image
  Widget _buildGameImage(String imagePath, String title) {
    // Check if the image is a network image
    if (imagePath.startsWith('http')) {
      return Image.network(
        imagePath,
        width: 150,
        height: 80,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          // Fallback to a colored container with an icon if image fails to load
          return Container(
            width: 150,
            height: 80,
            color: _getColorForGame(title),
            child: Center(
              child: Icon(
                _getFallbackIcon(title),
                color: Colors.white,
                size: 30,
              ),
            ),
          );
        },
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            width: 150,
            height: 80,
            color: _getColorForGame(title),
            child: const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
          );
        },
      );
    }

    // Check if it's an SVG asset
    else if (imagePath.toLowerCase().endsWith('.svg')) {
      try {
        return SvgPicture.asset(
          imagePath,
          width: 150,
          height: 80,
          fit: BoxFit.cover,
        );
      } catch (e) {
        // Fallback if SVG fails to load
        return Container(
          width: 150,
          height: 80,
          color: _getColorForGame(title),
          child: Center(
            child: Icon(
              _getFallbackIcon(title),
              color: Colors.white,
              size: 30,
            ),
          ),
        );
      }
    }

    // For other image types (jpg, png, etc.)
    else {
      try {
        return Image.asset(
          imagePath,
          width: 150,
          height: 80,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            // Fallback if image fails to load
            return Container(
              width: 150,
              height: 80,
              color: _getColorForGame(title),
              child: Center(
                child: Icon(
                  _getFallbackIcon(title),
                  color: Colors.white,
                  size: 30,
                ),
              ),
            );
          },
        );
      } catch (e) {
        // Fallback if image loading throws an exception
        return Container(
          width: 150,
          height: 80,
          color: _getColorForGame(title),
          child: Center(
            child: Icon(
              _getFallbackIcon(title),
              color: Colors.white,
              size: 30,
            ),
          ),
        );
      }
    }
  }

  // Helper method to get fallback icon based on game title
  IconData _getFallbackIcon(String title) {
    final lowerTitle = title.toLowerCase();
    if (lowerTitle.contains('aviator')) return Icons.flight;
    if (lowerTitle.contains('dice')) return Icons.casino;
    if (lowerTitle.contains('card')) return Icons.style;
    if (lowerTitle.contains('keno')) return Icons.grid_on;
    if (lowerTitle.contains('miner')) return Icons.construction;
    return Icons.gamepad; // Default icon
  }

  // Helper method to get color for game based on title
  Color _getColorForGame(String title) {
    final lowerTitle = title.toLowerCase();
    if (lowerTitle.contains('aviator')) return Colors.blue;
    if (lowerTitle.contains('dice')) return Colors.red;
    if (lowerTitle.contains('card')) return Colors.green;
    if (lowerTitle.contains('keno')) return Colors.purple;
    if (lowerTitle.contains('miner')) return Colors.orange;
    return Colors.teal; // Default color
  }

  // Helper method to get responsive spacing for quick actions
  double _getQuickActionSpacing() {
    final screenWidth = MediaQuery.of(context).size.width;
    // On smaller screens, use less spacing to prevent overlap
    if (screenWidth < 400) {
      return 8.0; // Reduced spacing for very small screens
    } else if (screenWidth < 600) {
      return 12.0; // Medium spacing for medium screens
    } else {
      return 16.0; // Normal spacing for large screens
    }
  }

  // Helper method to get responsive width for quick action items
  double _getQuickActionItemWidth() {
    final screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth < 400) {
      return 80.0; // Smaller width for very small screens
    } else if (screenWidth < 600) {
      return 90.0; // Medium width for medium screens
    } else {
      return 100.0; // Normal width for large screens
    }
  }

  // Helper method to get responsive height for quick action items
  double _getQuickActionItemHeight() {
    final screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth < 400) {
      return 80.0; // Smaller height for very small screens
    } else if (screenWidth < 600) {
      return 90.0; // Medium height for medium screens
    } else {
      return 100.0; // Normal height for large screens
    }
  }

  // Helper method to get responsive padding for quick action items
  double _getQuickActionPadding() {
    final screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth < 400) {
      return 8.0; // Smaller padding for very small screens
    } else if (screenWidth < 600) {
      return 12.0; // Medium padding for medium screens
    } else {
      return 16.0; // Normal padding for large screens
    }
  }

  // Helper method to get responsive icon size for quick action items
  double _getQuickActionIconSize() {
    final screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth < 400) {
      return 35.0; // Smaller icon for very small screens
    } else if (screenWidth < 600) {
      return 40.0; // Medium icon for medium screens
    } else {
      return 50.0; // Normal icon for large screens
    }
  }

  // Helper method to get responsive font size for quick action items
  double _getQuickActionFontSize() {
    final screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth < 400) {
      return 10.0; // Smaller font for very small screens
    } else if (screenWidth < 600) {
      return 11.0; // Medium font for medium screens
    } else {
      return 12.0; // Normal font for large screens
    }
  }

  // Helper method to navigate to LuckyBag Games
  void _navigateToLuckyBagGames() {
    // Simply navigate to the LuckyBag Games screen
    Navigator.pushNamed(context, AppRoutes.luckyBagGames);
  }

  // Helper method to check if quick actions will overflow
  bool _willQuickActionsOverflow() {
    final screenWidth = MediaQuery.of(context).size.width;
    final itemWidth = _getQuickActionItemWidth();
    final spacing = _getQuickActionSpacing();
    final totalWidth =
        (4 * itemWidth) + (3 * spacing) + 32; // 4 items + 3 spacings + padding
    return totalWidth > screenWidth;
  }

  // Helper method to build LuckyBag Games quick action item
  Widget _buildQuickActionItem(String title, String assetPath) {
    return GestureDetector(
      onTap: () {
        // Navigate to LuckyBag Games screen
        _navigateToLuckyBagGames();
      },
      child: Container(
        width: _getQuickActionItemWidth(), // Responsive width
        height: _getQuickActionItemHeight(), // Responsive height
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFD0D5DD)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        padding: EdgeInsets.symmetric(
          vertical: _getQuickActionPadding(),
          horizontal: _getQuickActionPadding(),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: _getQuickActionIconSize(), // Responsive icon container
              height: _getQuickActionIconSize(), // Responsive icon container
              child: Center(
                child: SvgPicture.asset(
                  assetPath,
                  height: _getQuickActionIconSize() - 15, // Responsive icon
                  width: _getQuickActionIconSize() - 15, // Responsive icon
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              style: TextStyle(
                fontSize: _getQuickActionFontSize(), // Responsive font
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  // Helper method to build transaction item
  Widget _buildTransactionItem(String title, String description, String time,
      String iconPath, Color iconBgColor) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD0D5DD)),
      ),
      child: Row(
        children: [
          SvgPicture.asset(
            iconPath,
            height: 40,
            width: 40,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade700,
                  ),
                ),
              ],
            ),
          ),
          Text(
            time,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }
}
