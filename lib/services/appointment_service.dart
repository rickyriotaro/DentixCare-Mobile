import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'auth_service.dart';

class AppointmentService {
  static Future<List<dynamic>> getAppointments({String? status}) async {
    final token = await AuthService.getToken();
    final queryParams = status != null ? '?status=$status' : '';
    
    print('APPOINTMENT SERVICE: GET /patient/appointments$queryParams');
    
    // Try /pasien/appointments first
    var response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/patient/appointments$queryParams'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    print('APPOINTMENT SERVICE STATUS: ${response.statusCode}');
    print('APPOINTMENT SERVICE BODY: ${response.body}');

    // If 404, try /appointments
    if (response.statusCode == 404) {
      response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/appointments$queryParams'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
    }

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data is List) return data;
      if (data is Map) return data['appointments'] ?? data['data'] ?? [];
      return [];
    }
    return [];
  }

  static Future<Map<String, dynamic>> getAppointmentDetail(int id) async {
    final token = await AuthService.getToken();
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/patient/appointments/$id'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['data'] ?? data;
    }
    throw Exception('Gagal memuat detail janji temu');
  }

  static Future<Map<String, dynamic>> createAppointment(
    Map<String, dynamic> appointmentData,
  ) async {
    final token = await AuthService.getToken();
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/patient/appointments'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(appointmentData),
    );

    final data = jsonDecode(response.body);
    if (response.statusCode == 200 || response.statusCode == 201) {
      return data['appointment'] ?? data['data'] ?? data;
    }
    throw Exception(data['message'] ?? 'Gagal membuat janji temu');
  }

  static Future<void> cancelAppointment(int id) async {
    final token = await AuthService.getToken();
    final response = await http.put(
      Uri.parse('${ApiConfig.baseUrl}/patient/appointments/$id/cancel'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode != 200) {
      throw Exception('Gagal membatalkan janji temu');
    }
  }

  /// GET /patient/appointments/slots?date=YYYY-MM-DD
  /// Returns { all_slots, unavailable } from the server
  static Future<Map<String, dynamic>> getAvailableSlots(String date) async {
    final token = await AuthService.getToken();
    final uri = Uri.parse('${ApiConfig.baseUrl}/patient/appointments/slots')
        .replace(queryParameters: {'date': date});

    debugPrint('getAvailableSlots URL: $uri');
    debugPrint('getAvailableSlots token: ${token?.substring(0, 10)}...');

    final response = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    debugPrint('getAvailableSlots status: ${response.statusCode}');
    debugPrint('getAvailableSlots body: ${response.body}');

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    throw Exception('Gagal memuat slot (${response.statusCode}): ${response.body}');
  }
}
