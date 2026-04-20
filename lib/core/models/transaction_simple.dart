import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'transaction.dart';

class SimpleTransaction {
  final String id;
  final String type;
  final String description;
  final double amount;
  final String status;
  final DateTime createdAt;
  final String? reference;
  final String? gameName;
  final String? channel;

  SimpleTransaction({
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

  factory SimpleTransaction.fromJson(Map<String, dynamic> json) {
    if (kDebugMode) {
      print('🚨 === SIMPLE TRANSACTION PARSING ===');
      print('📄 JSON: $json');
    }

    try {
      // Extract fields directly from your API format
      final id = json['id']?.toString() ?? '';
      final amount = (json['amount'] ?? 0).toDouble();
      final trxType = json['trxType'] ?? '';
      final status = json['status'] ?? '';
      final ref = json['ref'] ?? '';
      final channel = json['channel'] ?? '';

      // Parse date - handle your DD/MM/YYYY HH:mm:ss format
      DateTime createdAt;
      try {
        final dateStr = json['createdAt'] ?? '';
        if (dateStr.contains('/')) {
          createdAt = _parseCustomDateFormat(dateStr);
        } else {
          createdAt = DateTime.now();
        }
      } catch (e) {
        createdAt = DateTime.now();
      }

      // Handle description - use ref when description is null
      String description;
      if (json['description'] != null &&
          json['description'].toString().isNotEmpty) {
        description = json['description'];
      } else {
        // Use ref as description for your API format
        description = ref;
      }

      if (kDebugMode) {
        print(
            '✅ Parsed: ID=$id, Type=$trxType, Amount=$amount, Desc="$description"');
      }

      return SimpleTransaction(
        id: id,
        type: trxType,
        description: description,
        amount: amount,
        status: status,
        createdAt: createdAt,
        reference: ref,
        channel: channel,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ SIMPLE PARSING FAILED: $e');
        print('📄 JSON was: $json');
      }
      rethrow;
    }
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

  // Convert to original Transaction format for UI compatibility
  Transaction toTransaction() {
    return Transaction(
      id: id,
      type: type,
      description: description,
      amount: amount,
      status: status,
      createdAt: createdAt,
      reference: reference,
      gameName: gameName,
      channel: channel,
    );
  }
}

class SimpleTransactionResponse {
  final List<SimpleTransaction> transactions;
  final int total;
  final int currentPage;
  final int lastPage;

  SimpleTransactionResponse({
    required this.transactions,
    required this.total,
    required this.currentPage,
    required this.lastPage,
  });

  factory SimpleTransactionResponse.fromJson(Map<String, dynamic> json) {
    if (kDebugMode) {
      print('🚨 === SIMPLE TRANSACTION RESPONSE PARSING ===');
      print('📄 JSON: $json');
    }

    try {
      // Get transactions array
      final transactionsJson = json['transactions'] ?? [];

      if (kDebugMode) {
        print('📊 Found ${transactionsJson.length} transactions');
      }

      final transactions = <SimpleTransaction>[];

      for (int i = 0; i < transactionsJson.length; i++) {
        try {
          final transaction = SimpleTransaction.fromJson(transactionsJson[i]);
          transactions.add(transaction);
          if (kDebugMode) {
            print('✅ Added transaction ${i + 1}: ${transaction.id}');
          }
        } catch (e) {
          if (kDebugMode) {
            print('❌ Failed to parse transaction ${i + 1}: $e');
          }
          // Skip failed transactions
        }
      }

      return SimpleTransactionResponse(
        transactions: transactions,
        total: json['totalItems'] ?? transactions.length,
        currentPage: json['currentPage'] ?? 1,
        lastPage: json['totalPages'] ?? 1,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ SIMPLE RESPONSE PARSING FAILED: $e');
      }
      rethrow;
    }
  }
}
