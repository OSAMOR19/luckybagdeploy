import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import '../providers/transactions_provider.dart';
import '../../../core/models/transaction.dart';
import '../../auth/providers/auth_provider.dart';
import '../../../core/constants/font_constants.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  String selectedCategory = 'All Categories';

  final List<String> categories = [
    'All Categories',
    'Deposits',
    'Withdrawals',
    'Games',
    'Winnings',
    'Refunds',
  ];

  @override
  void initState() {
    super.initState();
    // Load transactions when screen initializes
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // Wait a bit for providers to be fully initialized
      await Future.delayed(const Duration(milliseconds: 500));

      final transactionsProvider =
          Provider.of<TransactionsProvider>(context, listen: false);
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      if (transactionsProvider.transactions.isEmpty &&
          !transactionsProvider.isLoading) {
        if (authProvider.token != null) {
          transactionsProvider.fetchTransactions(authToken: authProvider.token);
        }
      }

      // Listen to auth provider changes
      authProvider.addListener(() {
        if (authProvider.token != null &&
            transactionsProvider.transactions.isEmpty &&
            !transactionsProvider.isLoading) {
          transactionsProvider.fetchTransactions(authToken: authProvider.token);
        }
      });
    });
  }

  List<Transaction> get filteredTransactions {
    final transactionsProvider =
        Provider.of<TransactionsProvider>(context, listen: false);
    List<Transaction> filtered = transactionsProvider.transactions;

    // Filter by category
    if (selectedCategory != 'All Categories') {
      String filterType = selectedCategory;
      if (selectedCategory == 'Deposits') filterType = 'credit';
      if (selectedCategory == 'Withdrawals') filterType = 'debit';
      if (selectedCategory == 'Games') filterType = 'game';
      if (selectedCategory == 'Winnings') filterType = 'winning';
      if (selectedCategory == 'Refunds') filterType = 'refund';

      filtered = filtered
          .where((transaction) =>
              transaction.type.toLowerCase() == filterType.toLowerCase())
          .toList();
    }

    return filtered;
  }

  void _showCategoryModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Select Category',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                fontFamily: FontConstants.fontFamily,
              ),
            ),
            const SizedBox(height: 20),
            ...categories.map((category) => ListTile(
                  title: Text(
                    category,
                    style:
                        const TextStyle(fontFamily: FontConstants.fontFamily),
                  ),
                  onTap: () {
                    setState(() {
                      selectedCategory = category;
                    });
                    Navigator.pop(context);
                  },
                )),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'successful':
      case 'completed':
        return Colors.green;
      case 'failed':
        return Colors.red;
      case 'refunded':
        return Colors.purple;
      default:
        return Colors.grey;
    }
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
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Transactions',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 20,
            fontFamily: FontConstants.fontFamily,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: () {
              final authProvider =
                  Provider.of<AuthProvider>(context, listen: false);
              if (authProvider.token != null) {
                Provider.of<TransactionsProvider>(context, listen: false)
                    .refreshTransactions(authToken: authProvider.token);
              }
            },
            icon: const Icon(Icons.refresh, color: Colors.black),
          ),
        ],
      ),
      body: Column(
        children: [
          // Filters Section
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: Column(
              children: [
                // Category Filter
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: _showCategoryModal,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey.shade300),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                selectedCategory,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  fontFamily: FontConstants.fontFamily,
                                ),
                              ),
                              const Icon(
                                Icons.keyboard_arrow_down,
                                color: Colors.grey,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Transactions List
          Expanded(
            child: Consumer<TransactionsProvider>(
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
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontFamily: FontConstants.fontFamily,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () {
                              final authProvider = Provider.of<AuthProvider>(
                                  context,
                                  listen: false);
                              if (authProvider.token != null) {
                                transactionsProvider.fetchTransactions(
                                    authToken: authProvider.token);
                              }
                            },
                            child: const Text(
                              'Retry',
                              style: TextStyle(
                                  fontFamily: FontConstants.fontFamily),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                // Check if user is not authenticated
                final authProvider =
                    Provider.of<AuthProvider>(context, listen: false);
                if (!authProvider.isAuthenticated ||
                    authProvider.token == null) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        children: [
                          Icon(Icons.lock_outline,
                              color: Colors.grey, size: 48),
                          const SizedBox(height: 8),
                          Text(
                            'Authentication Required',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              fontFamily: FontConstants.fontFamily,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Please login to view your transactions',
                            style: TextStyle(
                              color: Colors.grey[500],
                              fontSize: 14,
                              fontFamily: FontConstants.fontFamily,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () {
                              Navigator.pushNamed(context, '/login');
                            },
                            child: const Text(
                              'Go to Login',
                              style: TextStyle(
                                  fontFamily: FontConstants.fontFamily),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final transactions = filteredTransactions;

                if (transactions.isEmpty) {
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
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              fontFamily: FontConstants.fontFamily,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Your transaction history will appear here',
                            style: TextStyle(
                              color: Colors.grey[500],
                              fontSize: 14,
                              fontFamily: FontConstants.fontFamily,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () {
                              final authProvider = Provider.of<AuthProvider>(
                                  context,
                                  listen: false);
                              if (authProvider.token != null) {
                                transactionsProvider.refreshTransactions(
                                    authToken: authProvider.token);
                              }
                            },
                            child: const Text(
                              'Refresh',
                              style: TextStyle(
                                  fontFamily: FontConstants.fontFamily),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    final authProvider =
                        Provider.of<AuthProvider>(context, listen: false);
                    if (authProvider.token != null) {
                      await transactionsProvider.refreshTransactions(
                          authToken: authProvider.token);
                    }
                  },
                  child: ListView.builder(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: transactions.length,
                    itemBuilder: (context, index) {
                      final transaction = transactions[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 16),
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
                        child: Row(
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8F9FA),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Center(
                                child: SvgPicture.asset(
                                  transaction.iconPath,
                                  width: 28,
                                  height: 28,
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    transaction.type,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black,
                                      fontFamily: FontConstants.fontFamily,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    transaction.description,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Color(0xFF6B7280),
                                      fontFamily: FontConstants.fontFamily,
                                      height: 1.4,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    transaction.formattedAmount,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.green,
                                      fontFamily: FontConstants.fontFamily,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          _getStatusColor(transaction.status),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      transaction.status,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.white,
                                        fontFamily: FontConstants.fontFamily,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              transaction.formattedTime,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF9CA3AF),
                                fontFamily: FontConstants.fontFamily,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
