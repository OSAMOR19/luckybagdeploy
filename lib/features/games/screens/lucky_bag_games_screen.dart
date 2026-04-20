import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import '../providers/tickets_provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../../games/providers/games_provider.dart'; // Added import for GamesProvider
import '../../../core/services/api_service.dart'; // Added import for ApiService
import '../../../core/models/game.dart'; // Added import for Game model

class LuckyBagGamesScreen extends StatefulWidget {
  const LuckyBagGamesScreen({Key? key}) : super(key: key);

  @override
  State<LuckyBagGamesScreen> createState() => _LuckyBagGamesScreenState();
}

class _LuckyBagGamesScreenState extends State<LuckyBagGamesScreen> {
  @override
  void initState() {
    super.initState();

    // Fetch latest LuckyBag games from API
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final gamesProvider = Provider.of<GamesProvider>(context, listen: false);
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      if (kDebugMode) {
        print('LuckyBagGamesScreen: Fetching games...');
        print(
            'LuckyBagGamesScreen: Auth token: ${authProvider.token != null ? "Present" : "Missing"}');
      }

      // Set auth token if available
      if (authProvider.token != null) {
        gamesProvider.setAuthToken(authProvider.token!);
      }

      gamesProvider.fetchLuckyBagGames();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Consumer<GamesProvider>(
          builder: (context, gamesProvider, child) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Lucky Bag Games',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 24,
                  ),
                ),
                if (gamesProvider.isLoading) ...[
                  const SizedBox(width: 12),
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Consumer<GamesProvider>(
          builder: (context, gamesProvider, child) {
            if (kDebugMode) {
              print('LuckyBagGamesScreen: Building UI');
              print(
                  'LuckyBagGamesScreen: isLoading: ${gamesProvider.isLoading}');
              print('LuckyBagGamesScreen: error: ${gamesProvider.error}');
              print(
                  'LuckyBagGamesScreen: games count: ${gamesProvider.luckyBagGames.length}');
            }

            // Show loading state while fetching games
            if (gamesProvider.isLoading) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text(
                      'Loading LuckyBag games...',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              );
            }

            // Show error state if there was an error
            if (gamesProvider.error != null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 64,
                        color: Colors.red,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        gamesProvider.error!
                                .contains('Server temporarily unavailable')
                            ? 'Server Unavailable'
                            : 'Failed to load games',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: gamesProvider.error!
                                  .contains('Server temporarily unavailable')
                              ? Colors.orange
                              : Colors.red,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        gamesProvider.error!
                                .contains('Server temporarily unavailable')
                            ? 'The server is temporarily unavailable. Please try again later.'
                            : gamesProvider.error!,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        onPressed: () {
                          final gamesProvider = Provider.of<GamesProvider>(
                              context,
                              listen: false);
                          gamesProvider.fetchLuckyBagGames(forceRefresh: true);
                        },
                        icon: const Icon(Icons.refresh),
                        label: const Text('Try Again'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            final games = gamesProvider.luckyBagGames;
            // Only show "No games" if we've actually tried to load and there are none
            // AND we're not currently loading AND there's no error
            if (games.isEmpty &&
                !gamesProvider.isLoading &&
                gamesProvider.error == null) {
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
                        fontWeight: FontWeight.w500,
                        color: Colors.grey,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Check back later for new games',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              );
            }

            return RefreshIndicator(
              onRefresh: () async {
                final gamesProvider =
                    Provider.of<GamesProvider>(context, listen: false);
                await gamesProvider.fetchLuckyBagGames(forceRefresh: true);
              },
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: games.length,
                separatorBuilder: (_, __) => const SizedBox(height: 16),
                itemBuilder: (context, index) {
                  final game = games[index];
                  return _buildGameCard(game);
                },
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildGameCard(Game game) {
    final String image =
        game.banner.isNotEmpty ? game.banner : 'assets/images/game1.jpg';
    final String name = game.title ?? game.gameType ?? 'Unknown';
    final String betAmount = game.betAmount ?? '₦100 to win ₦100,000';
    final String drawTime = game.drawTime ?? '10:30AM';
    return GestureDetector(
      onTap: () => _showGameModal(game),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(18)),
              child: image.isNotEmpty
                  ? image.endsWith('.svg')
                      ? SvgPicture.asset(
                          image,
                          height: 110,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          placeholderBuilder: (context) => Container(
                            height: 110,
                            color: Colors.grey.shade200,
                            child: const Center(
                                child: CircularProgressIndicator()),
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
                        )
                  : Container(
                      height: 110,
                      color: Colors.grey.shade200,
                      child: const Center(child: Icon(Icons.broken_image)),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          betAmount,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.grey,
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          drawTime,
                          style: const TextStyle(
                            fontWeight: FontWeight.w500,
                            fontSize: 13,
                            color: Colors.blue,
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ],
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

  void _showGameModal(Game game) {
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
                  insetPadding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Text(
                          'Confirmation for ${(game.title ?? game.gameType ?? '').toLowerCase()}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                          maxLines: 2,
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
                          '₦${game.amount ?? '0.00'}',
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
                                        game.amount?.toString() ?? '0') ??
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
                              '${ticketsController.text.isEmpty ? '0' : ticketsController.text} tickets × ₦${game.amount ?? '0.00'}',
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
                        'The game will begin by ${game.drawTime ?? '10:30am'} and the result shall be released by ${game.drawTimeFormatted ?? game.drawTime ?? '1:00pm'}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                        textAlign: TextAlign.center,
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
    Game game,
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
    final gameAmount = double.tryParse(game.amount?.toString() ?? '0') ?? 0;
    final totalAmount = ticketCount * gameAmount;

    if (kDebugMode) {
      print('Game ID: ${game.id}');
      print('Game Name: ${game.name}');
      print('Game Amount: $gameAmount');
      print('Ticket Count: $ticketCount');
      print('Total Amount: $totalAmount');
    }

    // Create ticket using game ID instead of game name
    final ticket = await ticketsProvider.createTicket(
      gameName: game.id ??
          game.name ??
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
          'gameName': game.title ?? game.gameType,
          'amount': '₦${totalAmount.toStringAsFixed(0)}',
          'tickets': ticketCount.toString(),
          'potentialWin': '₦100,000',
          'drawTime': game.drawTime,
          'resultTime': game.drawTimeFormatted ?? game.drawTime ?? '1:00pm',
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
  final Game game;
  final Function(BuildContext, Game, String, TicketsProvider) onConfirm;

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
