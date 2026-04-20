import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../notifications/screens/notifications_screen.dart';
import '../../games/providers/winners_provider.dart';
import '../../games/providers/tickets_provider.dart';
import '../../../core/models/winner.dart';
import '../../../core/models/game.dart';
import '../../../core/models/ticket.dart';
import 'package:provider/provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../widgets/ticket_details_modal.dart';

class ResultsScreen extends StatefulWidget {
  final bool showBottomNav;

  const ResultsScreen({
    Key? key,
    this.showBottomNav = true,
  }) : super(key: key);

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);

    // Fetch winners and purchased tickets when the screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final winnersProvider =
          Provider.of<WinnersProvider>(context, listen: false);
      final ticketsProvider =
          Provider.of<TicketsProvider>(context, listen: false);
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      if (authProvider.isAuthenticated && authProvider.token != null) {
        // Load winners and tickets immediately
        winnersProvider.fetchWinners(authToken: authProvider.token);
        ticketsProvider.fetchPurchasedTickets(authToken: authProvider.token);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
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
                child: const Text(
                  'JD',
                  style: TextStyle(
                    color: Colors.blue,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            const Spacer(),
            const Text(
              'Results',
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
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              labelColor: Colors.blue,
              unselectedLabelColor: Colors.grey,
              indicatorColor: Colors.blue,
              indicatorWeight: 3,
              tabs: const [
                Tab(text: 'My Tickets'),
                Tab(text: 'Past'),
                Tab(text: 'Winners'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildCurrentTab(),
                _buildPastTab(),
                _buildWinnersTab(),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: widget.showBottomNav
          ? BottomNavigationBar(
              currentIndex: 2, // Results tab selected
              type: BottomNavigationBarType.fixed,
              selectedItemColor: const Color(0xFF0059E6), // Updated to #0059E6
              unselectedItemColor: Colors.grey,
              items: [
                BottomNavigationBarItem(
                  icon: SvgPicture.asset(
                    'assets/icons/homeicon.svg',
                    color: Colors.grey,
                    width: 24,
                    height: 24,
                  ),
                  activeIcon: SvgPicture.asset(
                    'assets/icons/homeicon.svg',
                    color: const Color(0xFF0059E6),
                    width: 24,
                    height: 24,
                  ),
                  label: 'Home',
                ),
                BottomNavigationBarItem(
                  icon: SvgPicture.asset(
                    'assets/icons/gameicon.svg',
                    color: Colors.grey,
                    width: 24,
                    height: 24,
                  ),
                  activeIcon: SvgPicture.asset(
                    'assets/icons/gameicon.svg',
                    color: const Color(0xFF0059E6),
                    width: 24,
                    height: 24,
                  ),
                  label: 'Games',
                ),
                BottomNavigationBarItem(
                  icon: SvgPicture.asset(
                    'assets/icons/resultsicon.svg',
                    color: Colors.grey,
                    width: 24,
                    height: 24,
                  ),
                  activeIcon: SvgPicture.asset(
                    'assets/icons/resultsicon.svg',
                    color: const Color(0xFF0059E6),
                    width: 24,
                    height: 24,
                  ),
                  label: 'Results',
                ),
                BottomNavigationBarItem(
                  icon: SvgPicture.asset(
                    'assets/icons/transactionicon.svg',
                    color: Colors.grey,
                    width: 24,
                    height: 24,
                  ),
                  activeIcon: SvgPicture.asset(
                    'assets/icons/transactionicon.svg',
                    color: const Color(0xFF0059E6),
                    width: 24,
                    height: 24,
                  ),
                  label: 'Transactions',
                ),
              ],
              onTap: (index) {
                // Handle navigation
                if (index == 0) {
                  Navigator.pushReplacementNamed(context, '/home');
                } else if (index == 1) {
                  Navigator.pushReplacementNamed(context, '/games');
                } else if (index == 2) {
                  // We're already on the results screen, no need to navigate
                } else if (index == 3) {
                  // Navigate to profile screen with back button
                  Navigator.pushNamed(context, '/profile');
                }
              },
            )
          : null,
    );
  }

  // Current tab showing purchased tickets
  Widget _buildCurrentTab() {
    return Consumer<TicketsProvider>(
      builder: (context, ticketsProvider, _) {
        if (ticketsProvider.isLoading &&
            ticketsProvider.purchasedTickets.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (ticketsProvider.error != null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Error loading games: ${ticketsProvider.error}',
                    style: const TextStyle(color: Colors.red)),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    final authProvider =
                        Provider.of<AuthProvider>(context, listen: false);
                    if (authProvider.isAuthenticated &&
                        authProvider.token != null) {
                      ticketsProvider.fetchTickets(
                          forceRefresh: true, authToken: authProvider.token);
                    }
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }
        if (ticketsProvider.purchasedTickets.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.confirmation_number_outlined,
                      size: 60,
                      color: Colors.blue.withOpacity(0.7),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'No Purchased Tickets',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'You haven\'t purchased any tickets yet.\nGo to Lucky Bag to buy your first ticket!',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[600],
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton.icon(
                    onPressed: () {
                      final authProvider =
                          Provider.of<AuthProvider>(context, listen: false);
                      if (authProvider.isAuthenticated &&
                          authProvider.token != null) {
                        ticketsProvider.fetchPurchasedTickets(
                            forceRefresh: true, authToken: authProvider.token);
                      }
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Refresh Tickets'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12),
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: () {
            final authProvider =
                Provider.of<AuthProvider>(context, listen: false);
            if (authProvider.isAuthenticated && authProvider.token != null) {
              return ticketsProvider.refreshPurchasedTickets(
                  authToken: authProvider.token);
            }
            return Future.value();
          },
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: ticketsProvider.purchasedTickets.length,
            separatorBuilder: (_, __) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              final ticket = ticketsProvider.purchasedTickets[index];
              return _buildTicketCard(ticket);
            },
          ),
        );
      },
    );
  }

  // Past tab showing completed games
  Widget _buildPastTab() {
    return Consumer<TicketsProvider>(
      builder: (context, ticketsProvider, _) {
        if (ticketsProvider.isLoading && ticketsProvider.pastGames.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (ticketsProvider.error != null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Error loading games: ${ticketsProvider.error}',
                    style: const TextStyle(color: Colors.red)),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    final authProvider =
                        Provider.of<AuthProvider>(context, listen: false);
                    if (authProvider.isAuthenticated &&
                        authProvider.token != null) {
                      ticketsProvider.fetchTickets(
                          forceRefresh: true, authToken: authProvider.token);
                    }
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }
        if (ticketsProvider.pastGames.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.history,
                      size: 60,
                      color: Colors.grey.withOpacity(0.7),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'No Past Games',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'You haven\'t participated in any games yet.\nStart playing to see your game history!',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[600],
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton.icon(
                    onPressed: () {
                      final authProvider =
                          Provider.of<AuthProvider>(context, listen: false);
                      if (authProvider.isAuthenticated &&
                          authProvider.token != null) {
                        ticketsProvider.fetchTickets(
                            forceRefresh: true, authToken: authProvider.token);
                      }
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Refresh Games'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12),
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: () {
            final authProvider =
                Provider.of<AuthProvider>(context, listen: false);
            if (authProvider.isAuthenticated && authProvider.token != null) {
              return ticketsProvider.refreshTickets(
                  authToken: authProvider.token);
            }
            return Future.value();
          },
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: ticketsProvider.pastGames.length,
            separatorBuilder: (_, __) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              final game = ticketsProvider.pastGames[index];
              return _buildGameCardFromBackend(game, 'Completed');
            },
          ),
        );
      },
    );
  }

  // Winners tab showing recent winners
  Widget _buildWinnersTab() {
    return Consumer<WinnersProvider>(
      builder: (context, winnersProvider, _) {
        if (winnersProvider.isLoading && winnersProvider.winners.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (winnersProvider.error != null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Error loading winners: ${winnersProvider.error}',
                    style: const TextStyle(color: Colors.red)),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    final authProvider =
                        Provider.of<AuthProvider>(context, listen: false);
                    if (authProvider.isAuthenticated &&
                        authProvider.token != null) {
                      winnersProvider.fetchWinners(
                          forceRefresh: true, authToken: authProvider.token);
                    }
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }
        if (winnersProvider.winners.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.emoji_events_outlined,
                      size: 60,
                      color: Colors.blue.withOpacity(0.7),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'No Winners Yet',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[800],
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Be the first to win! Play games and check back here to see the lucky winners.',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[600],
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton.icon(
                    onPressed: () {
                      final authProvider =
                          Provider.of<AuthProvider>(context, listen: false);
                      if (authProvider.isAuthenticated &&
                          authProvider.token != null) {
                        winnersProvider.fetchWinners(
                            forceRefresh: true, authToken: authProvider.token);
                      }
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Refresh Winners'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12),
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: () {
            final authProvider =
                Provider.of<AuthProvider>(context, listen: false);
            if (authProvider.isAuthenticated && authProvider.token != null) {
              return winnersProvider.refreshWinners(
                  authToken: authProvider.token);
            }
            return Future.value();
          },
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: winnersProvider.winners.length,
            separatorBuilder: (_, __) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              final winner = winnersProvider.winners[index];
              return _buildWinnerCardBackend(winner);
            },
          ),
        );
      },
    );
  }

  // Helper method to build game card from backend data
  Widget _buildGameCardFromBackend(Game game, String status) {
    final drawTime = DateTime.tryParse(game.drawTime ?? '') ?? DateTime.now();
    final timeAgo = _formatTimeAgo(drawTime);
    final statusColor = status == 'Ongoing' ? Colors.blue : Colors.grey;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(25),
            ),
            child: Icon(
              Icons.games,
              color: statusColor,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  game.name ?? 'Unknown Game',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '₦${game.amount ?? '0.00'} to win ₦${(double.tryParse(game.amount ?? '0.00') ?? 0.0 * 1000).toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        status,
                        style: TextStyle(
                          fontSize: 12,
                          color: statusColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      timeAgo,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWinnerCardBackend(Winner winner) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: SvgPicture.asset(
                  'assets/icons/winnersicon.svg',
                  width: 40,
                  height: 40,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _maskUsername(winner.username),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Won ₦${winner.amountWon} in ${winner.gameName}',
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.green,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatTimeAgo(winner.drawTime),
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _maskUsername(String username) {
    if (username.length < 5) return username;
    // Mask all but first 3 and last 2 chars
    return username.replaceRange(
        3, username.length - 2, '*' * (username.length - 5));
  }

  String _formatTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final diff = now.difference(dateTime);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
  }

  // Show ticket details modal
  void _showTicketDetailsModal(Ticket ticket) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => TicketDetailsModal(ticket: ticket),
    );
  }

  // Build ticket card for purchased tickets
  Widget _buildTicketCard(Ticket ticket) {
    return GestureDetector(
      onTap: () => _showTicketDetailsModal(ticket),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with game name and status
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    ticket.gameName,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: ticket.status == 'pending'
                        ? Colors.orange.shade100
                        : ticket.status == 'won'
                            ? Colors.green.shade100
                            : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    ticket.status.toUpperCase(),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: ticket.status == 'pending'
                          ? Colors.orange.shade700
                          : ticket.status == 'won'
                              ? Colors.green.shade700
                              : Colors.grey.shade700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Ticket details
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Amount',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '₦${ticket.gameAmount.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Purchase Date',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        ticket.purchasedAtFormatted,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Ticket ID
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.confirmation_number_outlined,
                    size: 16,
                    color: Colors.grey[600],
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Ticket ID: ${ticket.id.substring(0, 8)}...',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
