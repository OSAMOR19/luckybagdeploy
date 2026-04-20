import 'package:flutter/foundation.dart';

class Ticket {
  final String id;
  final String gameId;
  final String gameName;
  final double gameAmount;
  final String status;
  final DateTime purchasedAt;
  final String purchasedAtFormatted;
  final String? companyId;
  final String? ticketNumber;
  final String? drawTime;
  final String? resultTime;

  Ticket({
    required this.id,
    required this.gameId,
    required this.gameName,
    required this.gameAmount,
    required this.status,
    required this.purchasedAt,
    required this.purchasedAtFormatted,
    this.companyId,
    this.ticketNumber,
    this.drawTime,
    this.resultTime,
  });

  factory Ticket.fromJson(Map<String, dynamic> json) {
    // Debug logging to see what we're getting
    if (kDebugMode) {
      print('🎫 === TICKET PARSING DEBUG ===');
      print('📄 Full JSON: $json');
      print('🔑 Available keys: ${json.keys.toList()}');
      print('🎮 Game name: ${json['game_id__name']}');
      print('💰 Game amount: ${json['game_id__amount']}');
      print('📅 Purchased at: ${json['purchased_at']}');
      print('📅 Purchased at formatted: ${json['purchased_at_formatted']}');
      print('⏰ Draw time: ${json['game_id__draw_time']}');
      print('================================');
    }

    return Ticket(
      id: json['id']?.toString() ?? '',
      gameId: json['game_id']?.toString() ?? '',
      // Use the nested game name from your API
      gameName: json['game_id__name']?.toString() ?? '',
      // Use the nested game amount from your API
      gameAmount:
          double.tryParse(json['game_id__amount']?.toString() ?? '0') ?? 0.0,
      status: json['status']?.toString() ?? 'pending',
      purchasedAt: DateTime.tryParse(json['purchased_at']?.toString() ?? '') ??
          DateTime.now(),
      purchasedAtFormatted: json['purchased_at_formatted']?.toString() ?? '',
      companyId: json['company_id']?.toString(),
      ticketNumber: json['ticket_number']?.toString(),
      // Use the nested draw time from your API
      drawTime: json['game_id__draw_time']?.toString(),
      resultTime: json['result_time']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'game_id': gameId,
      'game_name': gameName,
      'game_amount': gameAmount,
      'status': status,
      'purchased_at': purchasedAt.toIso8601String(),
      'purchased_at_formatted': purchasedAtFormatted,
      'company_id': companyId,
      'ticket_number': ticketNumber,
      'draw_time': drawTime,
      'result_time': resultTime,
    };
  }
}

class TicketResponse {
  final List<Ticket> tickets;
  final String? next;

  TicketResponse({
    required this.tickets,
    this.next,
  });

  factory TicketResponse.fromJson(Map<String, dynamic> json) {
    if (kDebugMode) {
      print('🎫 === TICKET RESPONSE PARSING ===');
      print('📄 Full response: $json');
      print('🔑 Response keys: ${json.keys.toList()}');
      print('📊 Items count: ${json['items']?.length ?? 0}');
    }

    final ticketsList = json['items'] ?? [];

    final tickets = <Ticket>[];
    for (int i = 0; i < ticketsList.length; i++) {
      try {
        final ticket = Ticket.fromJson(ticketsList[i]);
        tickets.add(ticket);
        if (kDebugMode) {
          print(
              '✅ Parsed ticket ${i + 1}: ${ticket.gameName} - ₦${ticket.gameAmount}');
        }
      } catch (e) {
        if (kDebugMode) {
          print('❌ Failed to parse ticket ${i + 1}: $e');
        }
      }
    }

    if (kDebugMode) {
      print('🎉 Successfully parsed ${tickets.length} tickets');
    }

    return TicketResponse(
      tickets: tickets,
      next: json['next'],
    );
  }
}
