import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class NetworkService {
  static const String baseUrl = 'https://api.rubyprospects.com/api';

  /// Check if the API server is accessible and returning JSON
  static Future<Map<String, dynamic>> checkApiHealth() async {
    try {
      if (kDebugMode) {
        print('NetworkService: Checking API health...');
      }

      final response = await http.get(
        Uri.parse('$baseUrl/health'),
        headers: {
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 10));

      if (kDebugMode) {
        print(
            'NetworkService: Health check response status: ${response.statusCode}');
        print('NetworkService: Health check response body: ${response.body}');
      }

      // Check if response is HTML instead of JSON
      if (response.body.trim().startsWith('<!DOCTYPE html>') ||
          response.body.trim().startsWith('<html>') ||
          response.body.trim().startsWith('<HTML>')) {
        return {
          'isHealthy': false,
          'error': 'API server is returning HTML instead of JSON',
          'statusCode': response.statusCode,
          'body': response.body.substring(0, 100) + '...',
        };
      }

      return {
        'isHealthy': response.statusCode == 200,
        'statusCode': response.statusCode,
        'body': response.body,
      };
    } catch (e) {
      if (kDebugMode) {
        print('NetworkService: Health check failed: $e');
      }
      return {
        'isHealthy': false,
        'error': e.toString(),
        'statusCode': null,
        'body': null,
      };
    }
  }

  /// Check basic internet connectivity
  static Future<bool> hasInternetConnection() async {
    try {
      final result = await InternetAddress.lookup('google.com');
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } catch (e) {
      if (kDebugMode) {
        print('NetworkService: No internet connection: $e');
      }
      return false;
    }
  }

  /// Test API endpoint directly
  static Future<Map<String, dynamic>> testApiEndpoint(String endpoint) async {
    try {
      if (kDebugMode) {
        print('NetworkService: Testing endpoint: $endpoint');
      }

      final response = await http.get(
        Uri.parse('$baseUrl$endpoint'),
        headers: {
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 10));

      if (kDebugMode) {
        print(
            'NetworkService: Endpoint test response status: ${response.statusCode}');
        print(
            'NetworkService: Endpoint test response body: ${response.body.substring(0, 200)}...');
      }

      // Check if response is HTML instead of JSON
      if (response.body.trim().startsWith('<!DOCTYPE html>') ||
          response.body.trim().startsWith('<html>') ||
          response.body.trim().startsWith('<HTML>')) {
        return {
          'isWorking': false,
          'error': 'API server is returning HTML instead of JSON',
          'statusCode': response.statusCode,
          'body': response.body.substring(0, 100) + '...',
        };
      }

      return {
        'isWorking': response.statusCode == 200,
        'statusCode': response.statusCode,
        'body': response.body,
      };
    } catch (e) {
      if (kDebugMode) {
        print('NetworkService: Endpoint test failed: $e');
      }
      return {
        'isWorking': false,
        'error': e.toString(),
        'statusCode': null,
        'body': null,
      };
    }
  }
}











