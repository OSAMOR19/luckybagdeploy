import 'package:flutter/foundation.dart';

class Winner {
  final String userId;
  final String username;
  final String ticketId;
  final String gameId;
  final String gameName;
  final String amountWon;
  final DateTime drawTime;
  final bool payout;
  final String companyId;
  final String ticketAmount;
  final String ticketDate;

  Winner({
    required this.userId,
    required this.username,
    required this.ticketId,
    required this.gameId,
    required this.gameName,
    required this.amountWon,
    required this.drawTime,
    required this.payout,
    required this.companyId,
    required this.ticketAmount,
    required this.ticketDate,
  });

  factory Winner.fromJson(Map<String, dynamic> json) {
    if (kDebugMode) {
      print('🏆 === WINNER PARSING DEBUG ===');
      print('📄 Full JSON: $json');
      print('🔑 Available keys: ${json.keys.toList()}');
      print('👤 User details: ${json['user_details']}');
      print('🎫 Ticket details: ${json['ticket_details']}');
      print('🎮 Game details: ${json['game_details']}');
      print('================================');
    }

    // Extract nested data from your API response
    final userDetails = json['user_details'] ?? {};
    final ticketDetails = json['ticket_details'] ?? {};
    final gameDetails = json['game_details'] ?? {};

    // Parse the date from your API format: "7/28/2025, 3:58:01 PM"
    DateTime drawTime;
    try {
      final drawDateStr = gameDetails['draw_date'] ?? '';
      if (drawDateStr.isNotEmpty) {
        drawTime = _parseCustomDateFormat(drawDateStr);
      } else {
        drawTime = DateTime.now();
      }
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ Date parsing failed: $e');
      }
      drawTime = DateTime.now();
    }

    if (kDebugMode) {
      print('✅ Parsed winner:');
      print('  👤 Username: ${userDetails['username']}');
      print('  🎫 Ticket ID: ${ticketDetails['id']}');
      print('  🎮 Game: ${gameDetails['game_name']}');
      print('  💰 Won: ${ticketDetails['won_amount']}');
      print('  📅 Draw time: $drawTime');
    }

    return Winner(
      userId: userDetails['username'] ?? '',
      username: userDetails['username'] ?? '',
      ticketId: ticketDetails['id'] ?? '',
      gameId: gameDetails['game_id'] ?? '',
      gameName: gameDetails['game_name'] ?? '',
      amountWon: ticketDetails['won_amount']?.toString() ?? '0',
      drawTime: drawTime,
      payout: ticketDetails['status'] == 'won',
      companyId: userDetails['company_id'] ?? '',
      ticketAmount: ticketDetails['ticket amount']?.toString() ?? '0',
      ticketDate: ticketDetails['date'] ?? '',
    );
  }

  // Parse custom date format: "7/28/2025, 3:58:01 PM"
  static DateTime _parseCustomDateFormat(String dateStr) {
    try {
      // Split date and time parts
      final parts = dateStr.split(', ');
      if (parts.length != 2) {
        throw FormatException('Invalid date format: $dateStr');
      }

      final datePart = parts[0]; // "7/28/2025"
      final timePart = parts[1]; // "3:58:01 PM"

      // Parse date part
      final dateComponents = datePart.split('/');
      if (dateComponents.length != 3) {
        throw FormatException('Invalid date part: $datePart');
      }

      final month = int.parse(dateComponents[0]);
      final day = int.parse(dateComponents[1]);
      final year = int.parse(dateComponents[2]);

      // Parse time part
      final timeComponents = timePart.split(' ');
      if (timeComponents.length != 2) {
        throw FormatException('Invalid time part: $timePart');
      }

      final timeStr = timeComponents[0]; // "3:58:01"
      final period = timeComponents[1]; // "PM"

      final timeParts = timeStr.split(':');
      if (timeParts.length != 3) {
        throw FormatException('Invalid time format: $timeStr');
      }

      int hour = int.parse(timeParts[0]);
      final minute = int.parse(timeParts[1]);
      final second = int.parse(timeParts[2]);

      // Convert to 24-hour format
      if (period.toUpperCase() == 'PM' && hour != 12) {
        hour += 12;
      } else if (period.toUpperCase() == 'AM' && hour == 12) {
        hour = 0;
      }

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
