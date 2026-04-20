import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../../wallet/providers/wallet_provider.dart';
import '../providers/tickets_provider.dart';
import '../providers/games_provider.dart';
import '../../../core/models/game.dart';
import '../../../core/models/ticket.dart';
import 'lucky_bag_games_screen.dart';

class LuckyBagScreen extends StatefulWidget {
  const LuckyBagScreen({super.key});

  @override
  State<LuckyBagScreen> createState() => _LuckyBagScreenState();
}

class _LuckyBagScreenState extends State<LuckyBagScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => GamesProvider(),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Column(
            children: [
              // Custom Top Navigation
              _buildTopNavigation(),
              // Content Area
              Expanded(
                child: _selectedIndex == 0
                    ? const LuckyBagGamesContent()
                    : const LuckyBagDrawsContent(),
              ),
            ],
          ),
        ),
        // Custom Bottom Navigation
        bottomNavigationBar: _buildBottomNavigation(),
      ),
    );
  }

  Widget _buildTopNavigation() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      width: double.infinity,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Left section: Back button and title
          Row(
            children: [
              // Back Button
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  child: const Icon(
                    Icons.arrow_back,
                    color: Colors.black,
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Lucky Bag Title with Icon
              Row(
                children: [
                  const Text(
                    'Lucky',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  const Text(
                    'Bag',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: Colors.yellow,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Icon(
                      Icons.shopping_bag,
                      color: Colors.black,
                      size: 14,
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Right section: Deposit, Balance, Notifications
          Flexible(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Deposit Button
                GestureDetector(
                  onTap: () {
                    // Navigate to home screen and select deposit tab
                    Navigator.pushReplacementNamed(context, '/main',
                        arguments: {'initialTab': 0, 'showDeposit': true});
                  },
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF3B82F6),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Text(
                      'Deposit',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Balance
                Flexible(
                  child: Consumer<WalletProvider>(
                    builder: (context, walletProvider, child) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          '₦${walletProvider.balance.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.black,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                // Notification Icon
                Stack(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.notifications_outlined,
                        color: Colors.black,
                        size: 18,
                      ),
                    ),
                    Positioned(
                      right: 4,
                      top: 4,
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: Colors.orange,
                          shape: BoxShape.circle,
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
    );
  }

  Widget _buildBottomNavigation() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: _buildNavItem(
                  icon: Icons.games_outlined,
                  label: 'Games',
                  isSelected: _selectedIndex == 0,
                  onTap: () => setState(() => _selectedIndex = 0),
                ),
              ),
              Expanded(
                child: _buildNavItem(
                  icon: Icons.casino_outlined,
                  label: 'Draws',
                  isSelected: _selectedIndex == 1,
                  onTap: () => setState(() => _selectedIndex = 1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isSelected ? const Color(0xFF3B82F6) : Colors.grey,
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? const Color(0xFF3B82F6) : Colors.grey,
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Content widget for Games tab
class LuckyBagGamesContent extends StatelessWidget {
  const LuckyBagGamesContent({super.key});

  @override
  Widget build(BuildContext context) {
    // Use the existing LuckyBagGamesScreen content but without the scaffold
    return const LuckyBagGamesScreenContent();
  }
}

// Content widget for Draws tab - My Tickets
class LuckyBagDrawsContent extends StatefulWidget {
  const LuckyBagDrawsContent({super.key});

  @override
  State<LuckyBagDrawsContent> createState() => _LuckyBagDrawsContentState();
}

class _LuckyBagDrawsContentState extends State<LuckyBagDrawsContent> {
  @override
  void initState() {
    super.initState();
    // Fetch purchased tickets when the screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ticketsProvider =
          Provider.of<TicketsProvider>(context, listen: false);
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      if (authProvider.isAuthenticated && authProvider.token != null) {
        // Load tickets immediately
        ticketsProvider.fetchPurchasedTickets(authToken: authProvider.token);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<TicketsProvider>(
      builder: (context, ticketsProvider, _) {
        if (ticketsProvider.isLoading &&
            ticketsProvider.purchasedTickets.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text(
                  'Loading your tickets...',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          );
        }

        if (ticketsProvider.purchasedTickets.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.confirmation_number_outlined,
                  size: 64,
                  color: Colors.grey[400],
                ),
                const SizedBox(height: 16),
                Text(
                  'No Purchased Tickets',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'You haven\'t purchased any LuckyBag tickets yet.',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[500],
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () {
                    // Navigate to games tab
                    final parentState =
                        context.findAncestorStateOfType<_LuckyBagScreenState>();
                    if (parentState != null) {
                      parentState.setState(() {
                        parentState._selectedIndex = 0;
                      });
                    }
                  },
                  icon: const Icon(Icons.games_outlined),
                  label: const Text('Browse Games'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF3B82F6),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () {
            final authProvider =
                Provider.of<AuthProvider>(context, listen: false);
            if (authProvider.isAuthenticated && authProvider.token != null) {
              return ticketsProvider.fetchPurchasedTickets(
                  authToken: authProvider.token);
            }
            return Future.value();
          },
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'My LuckyBag Tickets',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[800],
                      ),
                    ),
                    Text(
                      '${ticketsProvider.purchasedTickets.length} ticket${ticketsProvider.purchasedTickets.length == 1 ? '' : 's'}',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Tickets list
                Expanded(
                  child: ListView.builder(
                    itemCount: ticketsProvider.purchasedTickets.length,
                    itemBuilder: (context, index) {
                      final ticket = ticketsProvider.purchasedTickets[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: _buildTicketCard(ticket),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTicketCard(Ticket ticket) {
    return Container(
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
    );
  }
}

// Extract the content from LuckyBagGamesScreen to be reusable
class LuckyBagGamesScreenContent extends StatefulWidget {
  const LuckyBagGamesScreenContent({super.key});

  @override
  State<LuckyBagGamesScreenContent> createState() =>
      _LuckyBagGamesScreenContentState();
}

class _LuckyBagGamesScreenContentState
    extends State<LuckyBagGamesScreenContent> {
  @override
  void initState() {
    super.initState();
    // Fetch LuckyBag games when the screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final gamesProvider = Provider.of<GamesProvider>(context, listen: false);
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.isAuthenticated && authProvider.token != null) {
        // Clear cache and force refresh to get fresh data
        gamesProvider.clearLuckyBagCacheAndRefresh(
            authToken: authProvider.token);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<GamesProvider>(
      builder: (context, gamesProvider, _) {
        if (gamesProvider.isLoading && gamesProvider.luckyBagGames.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        if (gamesProvider.error != null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Error loading games: ${gamesProvider.error}',
                  style: const TextStyle(color: Colors.red),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    final authProvider =
                        Provider.of<AuthProvider>(context, listen: false);
                    if (authProvider.isAuthenticated &&
                        authProvider.token != null) {
                      gamesProvider.clearLuckyBagCacheAndRefresh(
                          authToken: authProvider.token);
                    }
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        if (gamesProvider.luckyBagGames.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.games_outlined,
                  size: 64,
                  color: Colors.grey,
                ),
                SizedBox(height: 16),
                Text(
                  'No LuckyBag games available',
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () {
            final authProvider =
                Provider.of<AuthProvider>(context, listen: false);
            if (authProvider.isAuthenticated && authProvider.token != null) {
              return gamesProvider.clearLuckyBagCacheAndRefresh(
                  authToken: authProvider.token);
            }
            return Future.value();
          },
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: ListView.builder(
              itemCount: gamesProvider.luckyBagGames.length,
              itemBuilder: (context, index) {
                final game = gamesProvider.luckyBagGames[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _buildGameCardFromBackend(game),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildGameCardFromBackend(Game game) {
    final name = game.name ?? 'Unknown Game';
    final betAmount =
        '₦${game.amount ?? '0.00'} to win ₦${(double.tryParse(game.amount ?? '0.00') ?? 0.0 * 1000).toStringAsFixed(0)}';
    final drawTime = game.drawTimeFormatted ?? game.drawTime ?? 'TBD';
    final image =
        game.banner.isNotEmpty ? game.banner : 'assets/images/game1.jpg';

    return _buildGameCard(name, betAmount, drawTime, image, {
      'name': name,
      'game_id': game.id ?? game.gameType,
      'amount': game.amount,
    });
  }

  Widget _buildGameCard(
    String name,
    String betAmount,
    String drawTime,
    String image,
    Map<String, dynamic> game,
  ) {
    return GestureDetector(
      onTap: () => _showGameModal(game),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              spreadRadius: 1,
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
              child: image.isNotEmpty
                  ? (image.startsWith('http')
                      ? Image.network(
                          image,
                          height: 110,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                            height: 110,
                            color: Colors.grey.shade200,
                            child:
                                const Center(child: Icon(Icons.broken_image)),
                          ),
                        )
                      : Image.asset(
                          image,
                          height: 110,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                            height: 110,
                            color: Colors.grey.shade200,
                            child:
                                const Center(child: Icon(Icons.broken_image)),
                          ),
                        ))
                  : Container(
                      height: 110,
                      color: Colors.grey.shade200,
                      child: const Center(child: Icon(Icons.broken_image)),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        betAmount,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        drawTime,
                        style: const TextStyle(
                          fontWeight: FontWeight.w500,
                          fontSize: 13,
                          color: Colors.blue,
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

  void _showGameModal(Map<String, dynamic> game) {
    // Clear any previous errors when opening the modal
    final ticketsProvider =
        Provider.of<TicketsProvider>(context, listen: false);
    ticketsProvider.clearErrors();

    final TextEditingController ticketsController =
        TextEditingController(); // Empty, no pre-filled text

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) {
        return Center(
          child: SingleChildScrollView(
            child: StatefulBuilder(
              builder: (context, setState) {
                return AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Text(
                          'Confirmation for ${game['name']?.toString().toLowerCase() ?? ''}',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text('Amount per Ticket'),
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 16),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(12),
                          color: Colors.grey.shade50,
                        ),
                        child: Text(
                          '₦${game['amount'] ?? '0.00'}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text('Amount of Tickets'),
                      const SizedBox(height: 6),
                      TextField(
                        controller: ticketsController,
                        keyboardType: TextInputType.number,
                        onChanged: (value) => setState(
                            () {}), // Trigger rebuild when value changes
                        decoration: InputDecoration(
                          hintText: 'Enter number of tickets (e.g., 1)',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.grey.shade300),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.grey.shade300),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Colors.blue),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Total amount display
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.blue.shade200),
                        ),
                        child: Column(
                          children: [
                            const Text(
                              'Total Amount',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: Colors.blue,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Builder(
                              builder: (context) {
                                final ticketCount =
                                    int.tryParse(ticketsController.text) ?? 0;
                                final gameAmount = double.tryParse(
                                        game['amount']?.toString() ?? '0') ??
                                    0;
                                final totalAmount = ticketCount * gameAmount;

                                return Text(
                                  '₦${totalAmount.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue,
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${ticketsController.text.isEmpty ? '0' : ticketsController.text} tickets × ₦${game['amount'] ?? '0.00'}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.blue,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'The game will begin by ${game['drawTime'] ?? '10:30am'} and the result shall be released by ${game['resultTime'] ?? '1:00pm'}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 24),
                      _ConfirmButton(
                        ticketsController: ticketsController,
                        game: game,
                        onConfirm: _handleConfirmTicket,
                      ),
                      if (context.watch<TicketsProvider>().createTicketError !=
                          null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                            context.watch<TicketsProvider>().createTicketError!,
                            style: const TextStyle(
                              color: Colors.red,
                              fontSize: 12,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleConfirmTicket(
    BuildContext context,
    Map<String, dynamic> game,
    String ticketsText,
    TicketsProvider ticketsProvider,
  ) async {
    // Get auth token and set it for the tickets provider
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.token != null) {
      ticketsProvider.setAuthToken(authProvider.token!);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Authentication required. Please login again.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Validate inputs
    if (ticketsText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter number of tickets'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Clean the input text (remove any non-digit characters)
    final cleanTicketsText = ticketsText.replaceAll(RegExp(r'[^\d]'), '');
    final ticketCount = int.tryParse(cleanTicketsText);

    if (ticketCount == null || ticketCount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid number of tickets'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Calculate total amount: tickets × game amount
    final gameAmount = double.tryParse(game['amount']?.toString() ?? '0') ?? 0;
    final totalAmount = ticketCount * gameAmount;

    // Create ticket using game ID instead of game name
    final ticket = await ticketsProvider.createTicket(
      gameName: game['id'] ??
          game['name'] ??
          'unknown', // Use game ID first, fallback to name
      amount: totalAmount,
      ticketCount: ticketCount,
    );

    if (ticket != null) {
      // Close the modal
      Navigator.of(context).pop();

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ticket created successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      // Navigate to ticket screen
      Navigator.pushNamed(
        context,
        '/ticket',
        arguments: {
          'gameName': game['name'],
          'amount': '₦${totalAmount.toStringAsFixed(0)}',
          'tickets': ticketCount.toString(),
          'potentialWin': '₦100,000',
          'drawTime': game['drawTime'],
          'resultTime': game['resultTime'],
          'ticketNumber': ticket.ticketNumber ??
              'TKT${DateTime.now().millisecondsSinceEpoch}',
          'drawDate': DateTime.now().toString().split(' ')[0],
        },
      );
    } else {
      // Error is already shown in the UI via the provider
    }
  }
}

class _ConfirmButton extends StatefulWidget {
  final TextEditingController ticketsController;
  final Map<String, dynamic> game;
  final Function(BuildContext, Map<String, dynamic>, String, TicketsProvider)
      onConfirm;

  const _ConfirmButton({
    required this.ticketsController,
    required this.game,
    required this.onConfirm,
  });

  @override
  State<_ConfirmButton> createState() => _ConfirmButtonState();
}

class _ConfirmButtonState extends State<_ConfirmButton> {
  @override
  void initState() {
    super.initState();
    widget.ticketsController.addListener(_updateState);
  }

  @override
  void dispose() {
    widget.ticketsController.removeListener(_updateState);
    super.dispose();
  }

  void _updateState() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<TicketsProvider>(
      builder: (context, ticketsProvider, child) {
        // Check if tickets field is filled
        final isTicketsFilled = widget.ticketsController.text.trim().isNotEmpty;
        final canProceed = isTicketsFilled && !ticketsProvider.isCreatingTicket;

        return SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: canProceed
                ? () => widget.onConfirm(
                      context,
                      widget.game,
                      widget.ticketsController.text,
                      ticketsProvider,
                    )
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  canProceed ? const Color(0xFF3B82F6) : Colors.grey,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: ticketsProvider.isCreatingTicket
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : Text(
                    canProceed ? 'Confirm' : 'Enter number of tickets',
                    style: const TextStyle(fontSize: 16),
                  ),
          ),
        );
      },
    );
  }
}
