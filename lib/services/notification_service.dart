import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'auth_service.dart';

class NotificationService {
  static Future<dynamic> getNotifications({bool unreadOnly = false}) async {
    final token = await AuthService.getToken();
    final queryParams = unreadOnly ? '?unread_only=true' : '';
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/patient/notifications$queryParams'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    debugPrint('NOTIF STATUS: ${response.statusCode}');
    debugPrint('NOTIF RESPONSE: ${response.body}');

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data;
    }
    throw Exception('Gagal memuat notifikasi (${response.statusCode})');
  }

  static Future<void> markAsRead(int id) async {
    final token = await AuthService.getToken();
    final response = await http.put(
      Uri.parse('${ApiConfig.baseUrl}/patient/notifications/$id/read'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode != 200) {
      throw Exception('Gagal menandai notifikasi');
    }
  }

  static Future<void> delete(int id) async {
    final token = await AuthService.getToken();
    final response = await http.delete(
      Uri.parse('${ApiConfig.baseUrl}/patient/notifications/$id'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode != 200) {
      throw Exception('Gagal menghapus notifikasi');
    }
  }
}
