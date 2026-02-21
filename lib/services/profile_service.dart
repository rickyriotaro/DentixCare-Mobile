import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';
import 'auth_service.dart';

class ProfileService {
  static Future<Map<String, dynamic>> getProfile() async {
    final token = await AuthService.getToken();
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/patient/profile'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    debugPrint('PROFILE STATUS: ${response.statusCode}');
    debugPrint('PROFILE RESPONSE: ${response.body}');

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data is Map<String, dynamic>) {
        return data['data'] ?? data['user'] ?? data;
      }
      throw Exception('Format respon tidak sesuai');
    }
    throw Exception('Gagal memuat profil (${response.statusCode})');
  }

  static Future<Map<String, dynamic>> updateProfile(
    Map<String, dynamic> profileData,
  ) async {
    final token = await AuthService.getToken();
    
    debugPrint('UPDATE PROFILE: Sending data = $profileData');
    debugPrint('UPDATE PROFILE: Token = ${token?.substring(0, 20)}...');
    
    final response = await http.put(
      Uri.parse('${ApiConfig.baseUrl}/patient/profile'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(profileData),
    );

    debugPrint('UPDATE PROFILE STATUS: ${response.statusCode}');
    debugPrint('UPDATE PROFILE RESPONSE: ${response.body}');

    final data = jsonDecode(response.body);
    if (response.statusCode == 200) {
      return data['data'] ?? data['user'] ?? data;
    }
    
    // Better error message handling
    String errorMessage = 'Gagal mengupdate profil';
    if (data['message'] != null) {
      errorMessage = data['message'];
    } else if (data['errors'] != null) {
      // Handle Laravel validation errors
      final errors = data['errors'] as Map<String, dynamic>;
      errorMessage = errors.values.first[0];
    }
    
    throw Exception(errorMessage);
  }

  static Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final token = await AuthService.getToken();
    
    final requestData = {
      'old_password': currentPassword,
      'new_password': newPassword,
      'new_password_confirmation': confirmPassword,
    };
    
    debugPrint('CHANGE PASSWORD: Sending request');
    debugPrint('CHANGE PASSWORD: Has current password = ${currentPassword.isNotEmpty}');
    debugPrint('CHANGE PASSWORD: Has new password = ${newPassword.isNotEmpty}');
    debugPrint('CHANGE PASSWORD: Has confirmation = ${confirmPassword.isNotEmpty}');
    
    final response = await http.put(
      Uri.parse('${ApiConfig.baseUrl}/patient/change-password'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(requestData),
    );

    debugPrint('CHANGE PASSWORD STATUS: ${response.statusCode}');
    debugPrint('CHANGE PASSWORD RESPONSE: ${response.body}');

    final data = jsonDecode(response.body);
    if (response.statusCode != 200) {
      // Better error handling
      String errorMessage = 'Gagal mengganti password';
      if (data['message'] != null) {
        errorMessage = data['message'];
      } else if (data['errors'] != null) {
        final errors = data['errors'] as Map<String, dynamic>;
        errorMessage = errors.values.first[0];
      }
      throw Exception(errorMessage);
    }
  }

  static Future<void> logout() async {
    final token = await AuthService.getToken();
    try {
      await http.post(
        Uri.parse('${ApiConfig.baseUrl}/logout'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
    } catch (_) {}

    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}
