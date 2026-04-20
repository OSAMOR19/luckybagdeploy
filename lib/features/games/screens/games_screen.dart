import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
// import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/models/game.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/services/api_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../../profile/widgets/profile_modal.dart';
import '../../notifications/screens/notifications_screen.dart';
import '../providers/games_provider.dart';
import '../../auth/providers/user_provider.dart';

class GamesScreen extends StatefulWidget {
  final bool showBottomNav;

  const GamesScreen({
    Key? key,
    this.showBottomNav = true,
  }) : super(key: key);

  @override
  State<GamesScreen> createState() => _GamesScreenState();
}

class _GamesScreenState extends State<GamesScreen> {
  int _selectedIndex = 1;

  @override
  void initState() {
    super.initState();
    final provider = Provider.of<GamesProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    // Only fetch if cache is expired (Lucky Bag is always present)
    if (!provider.isLoading) {
      provider.fetchGames(authToken: authProvider.token);
    }
    if (userProvider.userProfile == null && !userProvider.isLoading) {
      userProvider.fetchUserProfile(authToken: authProvider.token);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gamesProvider = Provider.of<GamesProvider>(context);
    final userProvider = Provider.of<UserProvider>(context);
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Row(
          children: [
            GestureDetector(
              onTap: () {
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
              'Games',
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
                fontSize: 24,
              ),
            ),
            const Spacer(),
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
      ),
      body: (gamesProvider.games.length <= 1 && gamesProvider.isLoading)
          ? const Center(child: CircularProgressIndicator())
          : gamesProvider.error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Error loading games',
                        style: TextStyle(fontSize: 18, color: Colors.red[700]),
                      ),
                      const SizedBox(height: 8),
                      Text(gamesProvider.error!,
                          style: TextStyle(color: Colors.grey[600])),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () {
                          final authProvider =
                              Provider.of<AuthProvider>(context, listen: false);
                          gamesProvider.fetchGames(
                              forceRefresh: true,
                              authToken: authProvider.token);
                        },
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () {
                    final authProvider =
                        Provider.of<AuthProvider>(context, listen: false);
                    return gamesProvider.refreshGames(
                        authToken: authProvider.token);
                  },
                  child: gamesProvider.games.isEmpty
                      ? const Center(child: Text('No games available'))
                      : SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16.0, vertical: 16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: gamesProvider.games
                                  .map((game) => Column(
                                        children: [
                                          _buildGameCard(game),
                                          const SizedBox(height: 16),
                                        ],
                                      ))
                                  .toList(),
                            ),
                          ),
                        ),
                ),
      bottomNavigationBar: widget.showBottomNav
          ? BottomNavigationBar(
              currentIndex: _selectedIndex,
              type: BottomNavigationBarType.fixed,
              selectedItemColor: const Color(0xFF0059E6),
              unselectedItemColor: Colors.grey,
              items: [
                BottomNavigationBarItem(
                  icon: SvgPicture.asset(
                    'assets/icons/homeicon.svg',
                    color: _selectedIndex == 0
                        ? const Color(0xFF0059E6)
                        : Colors.grey,
                    width: 24,
                    height: 24,
                  ),
                  label: 'Home',
                ),
                BottomNavigationBarItem(
                  icon: SvgPicture.asset(
                    'assets/icons/gameicon.svg',
                    color: _selectedIndex == 1
                        ? const Color(0xFF0059E6)
                        : Colors.grey,
                    width: 24,
                    height: 24,
                  ),
                  label: 'Games',
                ),
                BottomNavigationBarItem(
                  icon: SvgPicture.asset(
                    'assets/icons/resultsicon.svg',
                    color: _selectedIndex == 2
                        ? const Color(0xFF0059E6)
                        : Colors.grey,
                    width: 24,
                    height: 24,
                  ),
                  label: 'Results',
                ),
                BottomNavigationBarItem(
                  icon: SvgPicture.asset(
                    'assets/icons/transactionicon.svg',
                    color: _selectedIndex == 3
                        ? const Color(0xFF0059E6)
                        : Colors.grey,
                    width: 24,
                    height: 24,
                  ),
                  label: 'Transactions',
                ),
              ],
              onTap: (index) {
                setState(() {
                  _selectedIndex = index;
                });
                if (index == 0) {
                  Navigator.pushReplacementNamed(context, '/home');
                } else if (index == 2) {
                  Navigator.pushReplacementNamed(context, '/results');
                } else if (index == 3) {
                  Navigator.pushReplacementNamed(context, '/profile');
                }
              },
            )
          : null,
    );
  }

  // Play a virtual game
  Future<void> playGame(String gameType) async {
    // Handle Lucky Bag game differently
    if (gameType == 'lucky_bag') {
      Navigator.pushNamed(context, AppRoutes.luckyBag);
      return;
    }

    final apiService = ApiService();

    // Get the auth token and set it
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.token != null) {
      apiService.setAuthToken(authProvider.token!);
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
      final gameUrl = await apiService.playVirtualGame(gameType);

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

  Widget _buildGameCard(Game game) {
    final String title = game.title ?? game.gameType;
    final String betAmount = game.betAmount ?? '₦100 to win ₦100,000';
    final String drawTime = game.drawTime ?? '10:30AM';
    final String imagePath = game.banner.startsWith('http')
        ? game.banner
        : game.banner.startsWith('assets/')
            ? game.banner // Local asset path
            : game.banner.isNotEmpty
                ? 'https://yourbackendbaseurl.com${game.banner}' // Remote API path
                : 'assets/images/game1.jpg'; // Default fallback

    return GestureDetector(
      onTap: () {
        // Call playGame with the game type
        playGame(game.gameType);
      },
      child: Container(
        height: 180, // Increased height for better visual impact
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              spreadRadius: 1,
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            // Game image as background (full card)
            Positioned.fill(
              child: _buildGameImage(imagePath, title),
            ),
            // Dark overlay for better text visibility
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.3),
                      Colors.black.withOpacity(0.7),
                    ],
                  ),
                ),
              ),
            ),
            // Game information overlay
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Game type badge
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withOpacity(0.3)),
                    ),
                    child: Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  const Spacer(),
                  // Game details at bottom
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            betAmount,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                Icons.access_time,
                                color: Colors.white70,
                                size: 16,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                drawTime,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      // Play button
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.amber,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'PLAY',
                          style: TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Helper method to build game image with proper caching
  Widget _buildGameImage(String imagePath, String title) {
    // Check if it's a network image or local asset
    if (imagePath.startsWith('http')) {
      // For network images, check if it's SVG or other format
      if (imagePath.toLowerCase().endsWith('.svg')) {
        return SvgPicture.network(
          imagePath,
          fit: BoxFit.cover,
          placeholderBuilder: (BuildContext context) => Container(
            color: _getColorForGame(title),
            child: Center(child: _getFallbackIcon(title)),
          ),
        );
      } else {
        // For PNG, JPG, etc. with caching
        // In your _buildGameImage method, replace the CachedNetworkImage section with:

        // For PNG, JPG, etc.
        return Image.network(
          imagePath,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return Container(
              color: _getColorForGame(title),
              child: Center(
                child: CircularProgressIndicator(
                  value: loadingProgress.expectedTotalBytes != null
                      ? loadingProgress.cumulativeBytesLoaded /
                          loadingProgress.expectedTotalBytes!
                      : null,
                ),
              ),
            );
          },
          errorBuilder: (context, error, stackTrace) => Container(
            color: _getColorForGame(title),
            child: Center(child: _getFallbackIcon(title)),
          ),
        );
      }
    } else {
      // For local assets
      try {
        if (imagePath.toLowerCase().endsWith('.svg')) {
          return SvgPicture.asset(
            imagePath,
            fit: BoxFit.cover,
            placeholderBuilder: (BuildContext context) => Container(
              color: _getColorForGame(title),
              child: Center(child: _getFallbackIcon(title)),
            ),
          );
        } else {
          return Image.asset(
            imagePath,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              color: _getColorForGame(title),
              child: Center(child: _getFallbackIcon(title)),
            ),
          );
        }
      } catch (e) {
        // If loading fails, show a fallback
        return Container(
          color: _getColorForGame(title),
          child: Center(child: _getFallbackIcon(title)),
        );
      }
    }
  }

  // Helper method to get a fallback icon based on game title
  Widget _getFallbackIcon(String gameTitle) {
    IconData iconData;
    double size = 48;
    Color color = Colors.white;

    switch (gameTitle) {
      case 'Oshofri':
        iconData = Icons.monetization_on;
        break;
      case 'Japa Deluxe':
        iconData = Icons.airplanemode_active;
        break;
      case 'Big Bag':
        iconData = Icons.shopping_bag;
        break;
      case 'Mega Flex':
        iconData = Icons.flash_on;
        break;
      case 'Mega Draw':
        iconData = Icons.emoji_events;
        break;
      default:
        iconData = Icons.games;
    }

    return Icon(
      iconData,
      size: size,
      color: color,
    );
  }

  // Helper method to get a background color based on game title
  Color _getColorForGame(String gameTitle) {
    switch (gameTitle) {
      case 'Oshofri':
        return Colors.amber.shade200;
      case 'Japa Deluxe':
        return Colors.blue.shade200;
      case 'Big Bag':
        return Colors.purple.shade200;
      case 'Mega Flex':
        return Colors.orange.shade200;
      case 'Mega Draw':
        return Colors.green.shade200;
      default:
        return Colors.grey.shade200;
    }
  }

  // Methods for showing confirmation dialog and navigating to ticket screen have been removed
  // as per the requirement to remove the modal and ticket step
}
