import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'; // Added for kDebugMode

class Transaction {
  final String id;
  final String type;
  final String description;
  final double amount;
  final String status;
  final DateTime createdAt;
  final String? reference;
  final String? gameName;
  final String? channel;

  Transaction({
    required this.id,
    required this.type,
    required this.description,
    required this.amount,
    required this.status,
    required this.createdAt,
    this.reference,
    this.gameName,
    this.channel,
  });

  factory Transaction.fromJson(Map<String, dynamic> json) {
    if (kDebugMode) {
      print('🚨 === EMERGENCY DEBUG: Transaction Parsing ===');
      print('📄 Full JSON: $json');
      print('🔑 Available keys: ${json.keys.toList()}');
      print('🆔 ID field: ${json['id']} (type: ${json['id'].runtimeType})');
      print(
          '💰 Amount field: ${json['amount']} (type: ${json['amount'].runtimeType})');
      print(
          '📊 TrxType field: ${json['trxType']} (type: ${json['trxType'].runtimeType})');
      print(
          '⚡ Status field: ${json['status']} (type: ${json['status'].runtimeType})');
      print(
          '📅 CreatedAt field: ${json['createdAt']} (type: ${json['createdAt'].runtimeType})');
      print('🔗 Ref field: ${json['ref']} (type: ${json['ref'].runtimeType})');
      print(
          '📝 Description field: ${json['description']} (type: ${json['description'].runtimeType})');
      print('===============================================');
    }

    // Try different possible field names for transaction type
    String trxType = json['trxType'] ??
        json['type'] ??
        json['transaction_type'] ??
        json['transactionType'] ??
        '';

    // Try different possible field names for ID
    String id = json['id']?.toString() ??
        json['transaction_id']?.toString() ??
        json['transactionId']?.toString() ??
        '';

    // Try different possible field names for amount
    double amount = 0.0;
    if (json['amount'] != null) {
      amount = (json['amount'] is String)
          ? double.tryParse(json['amount']) ?? 0.0
          : (json['amount'] ?? 0.0).toDouble();
    }

    // Try different possible field names for status
    String status =
        json['status'] ?? json['transaction_status'] ?? json['state'] ?? '';

    // Try different possible field names for created date
    DateTime createdAt;
    try {
      String dateStr = json['createdAt'] ??
          json['created_at'] ??
          json['date'] ??
          json['timestamp'] ??
          DateTime.now().toIso8601String();

      // Handle different date formats
      if (dateStr.contains('/')) {
        // Handle DD/MM/YYYY HH:mm:ss format from your API
        createdAt = _parseCustomDateFormat(dateStr);
      } else {
        // Handle ISO format
        createdAt = DateTime.parse(dateStr);
      }
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ Date parsing failed, using current time: $e');
        print('Date string was: ${json['createdAt']}');
      }
      createdAt = DateTime.now();
    }

    // Handle description and reference fields
    // In your API, when description is null, the ref field contains the actual description
    String description =
        json['description'] ?? json['narration'] ?? json['details'] ?? '';

    String? reference;

    // If description is empty/null, check if ref contains descriptive text
    if (description.isEmpty) {
      String refValue = json['ref'] ?? '';

      // Check if ref looks like a description (contains spaces and readable text)
      if (refValue.contains(' ') &&
          (refValue.toLowerCase().contains('ticket') ||
              refValue.toLowerCase().contains('deposit') ||
              refValue.toLowerCase().contains('withdrawal') ||
              refValue.toLowerCase().contains('game'))) {
        // Use ref as description
        description = refValue;
        reference = refValue; // Also keep as reference
      } else {
        // ref looks like a transaction ID, use it as reference and generate description
        reference = refValue;
        if (trxType.toLowerCase() == 'credit') {
          description = 'Deposit of ₦${amount.toStringAsFixed(2)}';
        } else if (trxType.toLowerCase() == 'debit') {
          description = 'Withdrawal of ₦${amount.toStringAsFixed(2)}';
        } else {
          description = 'Transaction of ₦${amount.toStringAsFixed(2)}';
        }
      }
    } else {
      // Description exists, use ref as reference
      reference = json['ref'] ??
          json['reference'] ??
          json['transaction_ref'] ??
          json['txn_ref'];
    }

    if (kDebugMode) {
      print('✅ About to create Transaction object with:');
      print('  🆔 ID: "$id" (${id.isEmpty ? 'EMPTY!' : 'OK'})');
      print('  📊 Type: "$trxType" (${trxType.isEmpty ? 'EMPTY!' : 'OK'})');
      print('  💰 Amount: $amount');
      print('  ⚡ Status: "$status" (${status.isEmpty ? 'EMPTY!' : 'OK'})');
      print('  📅 CreatedAt: $createdAt');
      print('  🔗 Reference: "$reference"');
      print(
          '  📝 Description: "$description" (${description.isEmpty ? 'EMPTY!' : 'OK'})');
      print('  🎮 Channel: "${json['channel']}"');
    }

    // Validate required fields before creating Transaction
    if (id.isEmpty) {
      throw Exception('Transaction ID is empty or null');
    }
    if (trxType.isEmpty) {
      throw Exception('Transaction type is empty or null');
    }
    if (description.isEmpty) {
      throw Exception('Transaction description is empty');
    }

    final transaction = Transaction(
      id: id,
      type: trxType,
      description: description,
      amount: amount,
      status: status,
      createdAt: createdAt,
      reference: reference,
      gameName: json['game_name'] ?? json['gameName'],
      channel: json['channel'] ?? json['payment_channel'],
    );

    if (kDebugMode) {
      print('🎉 Transaction created successfully: ${transaction.id}');
    }

    return transaction;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type,
      'description': description,
      'amount': amount,
      'status': status,
      'created_at': createdAt.toIso8601String(),
      'reference': reference,
      'game_name': gameName,
      'channel': channel,
    };
  }

  // Get the appropriate icon path based on transaction type
  String get iconPath {
    switch (type.toLowerCase()) {
      case 'credit':
        return 'assets/icons/depositicon.svg';
      case 'debit':
        return 'assets/icons/withdrawalicon.svg';
      case 'game':
      case 'gaming':
        return 'assets/icons/gameicon.svg';
      case 'winning':
      case 'bonus':
        return 'assets/icons/winnersicon.svg';
      case 'refund':
        return 'assets/icons/transactionicon.svg';
      default:
        return 'assets/icons/transactionicon.svg';
    }
  }

  // Get the appropriate color based on transaction type
  Color get iconColor {
    switch (type.toLowerCase()) {
      case 'credit':
        return Colors.blue;
      case 'debit':
        return Colors.cyan;
      case 'game':
      case 'gaming':
        return Colors.orange;
      case 'winning':
      case 'bonus':
        return Colors.green;
      case 'refund':
        return Colors.purple;
      default:
        return Colors.teal;
    }
  }

  // Format the time for display
  String get formattedTime {
    final now = DateTime.now();
    final difference = now.difference(createdAt);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  // Format amount for display
  String get formattedAmount {
    return '₦${amount.toStringAsFixed(2)}';
  }

  // Parse custom date format: DD/MM/YYYY HH:mm:ss
  static DateTime _parseCustomDateFormat(String dateStr) {
    try {
      // Split date and time parts
      final parts = dateStr.split(' ');
      if (parts.length != 2) {
        throw FormatException('Invalid date format: $dateStr');
      }

      final datePart = parts[0]; // DD/MM/YYYY
      final timePart = parts[1]; // HH:mm:ss

      // Parse date part
      final dateComponents = datePart.split('/');
      if (dateComponents.length != 3) {
        throw FormatException('Invalid date part: $datePart');
      }

      final day = int.parse(dateComponents[0]);
      final month = int.parse(dateComponents[1]);
      final year = int.parse(dateComponents[2]);

      // Parse time part
      final timeComponents = timePart.split(':');
      if (timeComponents.length != 3) {
        throw FormatException('Invalid time part: $timePart');
      }

      final hour = int.parse(timeComponents[0]);
      final minute = int.parse(timeComponents[1]);
      final second = int.parse(timeComponents[2]);

      return DateTime(year, month, day, hour, minute, second);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Custom date parsing failed for: $dateStr, error: $e');
      }
      // Fallback to current time if parsing fails
      return DateTime.now();
    }
  }
}

class TransactionResponse {
  final List<Transaction> transactions;
  final int total;
  final int currentPage;
  final int lastPage;

  TransactionResponse({
    required this.transactions,
    required this.total,
    required this.currentPage,
    required this.lastPage,
  });

  factory TransactionResponse.fromJson(Map<String, dynamic> json) {
    if (kDebugMode) {
      print('Parsing TransactionResponse from JSON:');
      print('JSON keys: ${json.keys.toList()}');
      print('Full JSON: $json');
    }

    // Handle different possible response formats
    List<dynamic> transactionsJson = [];

    // Try different possible keys for transactions array
    if (json['transactions'] != null) {
      transactionsJson = json['transactions'];
    } else if (json['data'] != null && json['data'] is List) {
      transactionsJson = json['data'];
    } else if (json['items'] != null) {
      transactionsJson = json['items'];
    } else if (json['results'] != null) {
      transactionsJson = json['results'];
    }

    if (kDebugMode) {
      print('Transactions JSON array length: ${transactionsJson.length}');
      if (transactionsJson.isNotEmpty) {
        print('First transaction: ${transactionsJson.first}');
      }
    }

    final transactions = <Transaction>[];

    for (int i = 0; i < transactionsJson.length; i++) {
      var transactionJson = transactionsJson[i];
      try {
        if (kDebugMode) {
          print(
              '🔄 === Parsing transaction ${i + 1}/${transactionsJson.length} ===');
          print('Transaction JSON: $transactionJson');
          print('Transaction keys: ${transactionJson.keys.toList()}');
        }

        final transaction = Transaction.fromJson(transactionJson);
        transactions.add(transaction);

        if (kDebugMode) {
          print(
              '✅ Successfully parsed transaction ${i + 1}: ${transaction.id}');
        }
      } catch (e, stackTrace) {
        if (kDebugMode) {
          print('❌ CRITICAL ERROR parsing transaction ${i + 1}: $e');
          print('📄 Failed transaction data: $transactionJson');
          print('🔑 Available keys: ${transactionJson.keys.toList()}');
          print('📚 Stack trace: $stackTrace');
          print('⚠️ This transaction will be SKIPPED');
        }
        // Skip failed transactions instead of adding placeholders
        continue;
      }
    }

    if (kDebugMode) {
      print('Successfully parsed ${transactions.length} transactions');
    }

    // Handle different possible keys for pagination
    int total = json['totalItems'] ??
        json['total'] ??
        json['count'] ??
        transactions.length;

    int currentPage =
        json['currentPage'] ?? json['current_page'] ?? json['page'] ?? 1;

    int lastPage =
        json['totalPages'] ?? json['last_page'] ?? json['pages'] ?? 1;

    return TransactionResponse(
      transactions: transactions,
      total: total,
      currentPage: currentPage,
      lastPage: lastPage,
    );
  }
}
