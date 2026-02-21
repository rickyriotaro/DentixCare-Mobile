import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'auth_service.dart';

class DashboardService {
  static Future<List<dynamic>> getUpcomingSchedules() async {
    try {
      final token = await AuthService.getToken();
      if (token == null) {
        throw Exception('No token found');
      }

      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/patient/upcoming-schedules'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      debugPrint('Dashboard Response: ${response.statusCode}');
      debugPrint('Dashboard Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        // API returns schedules wrapped in 'schedules' key
        if (data is Map && data.containsKey('schedules')) {
          return data['schedules'] as List<dynamic>;
        } else if (data is List) {
          return data;
        } else if (data is Map && data.containsKey('data')) {
          return data['data'] as List<dynamic>;
        } else {
          return [];
        }
      } else {
        debugPrint('Failed to load schedules: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      debugPrint('DASHBOARD ERROR: $e');
      return [];
    }
  }
}
