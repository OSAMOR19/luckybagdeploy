import 'dart:convert';
import 'package:flutter/foundation.dart';

class Game {
  final String gameType;
  final String url;
  final String banner;
  final String? title;
  final String? betAmount;
  final String? drawTime;

  // New fields for LuckyBag games from API
  final String? id;
  final String? name;
  final String? amount;
  final int? drawInterval;
  final int? winningPercentage;
  final int? maxWinners;
  final bool? weightedDistribution;
  final String? status;
  final String? createdAt;
  final String? createdAtFormatted;
  final String? drawTimeFormatted;

  Game({
    required this.gameType,
    required this.url,
    required this.banner,
    this.title,
    this.betAmount,
    this.drawTime,
    // New optional fields
    this.id,
    this.name,
    this.amount,
    this.drawInterval,
    this.winningPercentage,
    this.maxWinners,
    this.weightedDistribution,
    this.status,
    this.createdAt,
    this.createdAtFormatted,
    this.drawTimeFormatted,
  });

  factory Game.fromJson(Map<String, dynamic> json) {
    if (kDebugMode) {
      print('Game.fromJson: Parsing game data: $json');
    }

    // Check if this is a LuckyBag game (has game_id field)
    if (json['game_id'] != null) {
      if (kDebugMode) {
        print(
            'Game.fromJson: Detected LuckyBag game with ID: ${json['game_id']}');
      }

      if (kDebugMode) {
        print('Game.fromJson: Extracting fields from JSON...');
        print('  - game_id: ${json['game_id']}');
        print('  - name: ${json['name']}');
        print('  - amount: ${json['amount']}');
      }

      // LuckyBag game from API
      final game = Game(
        gameType: json['name']?.toString() ?? '',
        url: '', // No URL for LuckyBag games
        banner: 'assets/images/game3.jpg', // Default banner for LuckyBag
        title: json['name']?.toString() ?? '',
        betAmount: '₦${json['amount']?.toString() ?? '0.00'}',
        drawTime: json['draw_time_formatted']?.toString() ??
            json['draw_time']?.toString() ??
            '',
        // New fields
        id: json['game_id']?.toString(),
        name: json['name']?.toString(),
        amount: json['amount']?.toString(),
        drawInterval: json['draw_interval'] as int?,
        winningPercentage: json['winning_percentage'] as int?,
        maxWinners: json['max_winners'] as int?,
        weightedDistribution: json['weighted_distribution'] as bool?,
        status: json['status']?.toString(),
        createdAt: json['created_at']?.toString(),
        createdAtFormatted: json['created_at_formatted']?.toString(),
        drawTimeFormatted: json['draw_time_formatted']?.toString(),
      );

      if (kDebugMode) {
        print(
            'Game.fromJson: Created LuckyBag game: ${game.name} (${game.id})');
        print('  - gameType: ${game.gameType}');
        print('  - title: ${game.title}');
      }

      return game;
    } else {
      if (kDebugMode) {
        print('Game.fromJson: Detected virtual game');
      }

      // Original virtual game structure
      return Game(
        gameType: json['game_type'] ?? '',
        url: json['url'] ?? '',
        banner: json['banner'] ?? '',
        title: json['title'] ?? json['game_type'] ?? '',
        betAmount: json['bet_amount'] ?? '₦100 to win ₦100,000',
        drawTime: json['draw_time'] ?? '10:30AM',
      );
    }
  }

  Map<String, dynamic> toJson() {
    if (id != null) {
      // LuckyBag game
      return {
        'id': id,
        'name': name,
        'amount': amount,
        'draw_interval': drawInterval,
        'winning_percentage': winningPercentage,
        'max_winners': maxWinners,
        'weighted_distribution': weightedDistribution,
        'draw_time': drawTime,
        'status': status,
        'created_at': createdAt,
        'created_at_formatted': createdAtFormatted,
        'draw_time_formatted': drawTimeFormatted,
      };
    } else {
      // Virtual game
      return {
        'game_type': gameType,
        'url': url,
        'banner': banner,
        'title': title,
        'bet_amount': betAmount,
        'draw_time': drawTime,
      };
    }
  }

  @override
  String toString() {
    return jsonEncode(toJson());
  }
}
