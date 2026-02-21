import 'package:http/http.dart' as http;
import 'dart:convert';

class PaymentConfig {
  final String environment;
  final String clientKey;
  final String? snapUrl;
  final String? apiUrl;
  final bool is3ds;

  PaymentConfig({
    required this.environment,
    required this.clientKey,
    this.snapUrl,
    this.apiUrl,
    this.is3ds = true,
  });

  bool get isProduction => environment.toLowerCase() == 'production';

  factory PaymentConfig.fromJson(Map<String, dynamic> json) {
    return PaymentConfig(
      environment: json['environment'] ?? 'sandbox',
      clientKey: json['client_key'] ?? '',
      snapUrl: json['snap_url'],
      apiUrl: json['api_url'],
      is3ds: json['is_3ds'] ?? true,
    );
  }

  static PaymentConfig defaultSandbox() {
    return PaymentConfig(
      environment: 'sandbox',
      clientKey: 'SB-Mid-client-xxxxxxxxxxxx',
      is3ds: true,
    );
  }

  String getSnapRedirectUrl(String snapToken) {
    final baseUrl = isProduction
        ? 'https://app.midtrans.com/snap/v2/vtweb/'
        : 'https://app.sandbox.midtrans.com/snap/v2/vtweb/';
    return '$baseUrl$snapToken';
  }
}

class PaymentConfigService {
  static const String _apiBaseUrl = 'https://rants.my.id/api';
  static PaymentConfig? _cachedConfig;
  static DateTime? _lastFetch;
  static const Duration _cacheExpiry = Duration(minutes: 30);

  static Future<PaymentConfig> getConfig({bool forceRefresh = false}) async {
    if (!forceRefresh && 
        _cachedConfig != null && 
        _lastFetch != null &&
        DateTime.now().difference(_lastFetch!) < _cacheExpiry) {
      return _cachedConfig!;
    }
    
    try {
      final response = await http.get(
        Uri.parse('$_apiBaseUrl/payment/config'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 15));
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] != null) {
          _cachedConfig = PaymentConfig.fromJson(data['data']);
          _lastFetch = DateTime.now();
          return _cachedConfig!;
        }
      }
      return _getDefaultConfig();
    } catch (e) {
      return _getDefaultConfig();
    }
  }

  static Future<String?> getClientKey() async {
    try {
      final config = await getConfig();
      return config.clientKey;
    } catch (e) {
      return null;
    }
  }

  static Future<String> getSnapUrl() async {
    try {
      final config = await getConfig();
      return config.snapUrl ?? 
          (config.isProduction 
              ? 'https://app.midtrans.com/snap/snap.js'
              : 'https://app.sandbox.midtrans.com/snap/snap.js');
    } catch (e) {
      return 'https://app.sandbox.midtrans.com/snap/snap.js';
    }
  }

  static Future<String> getSnapRedirectUrl(String snapToken) async {
    try {
      final config = await getConfig();
      return config.getSnapRedirectUrl(snapToken);
    } catch (e) {
      return 'https://app.sandbox.midtrans.com/snap/v2/vtweb/$snapToken';
    }
  }

  static Future<bool> isProduction() async {
    try {
      final config = await getConfig();
      return config.isProduction;
    } catch (e) {
      return false; 
    }
  }

  static void clearCache() {
    _cachedConfig = null;
    _lastFetch = null;
  }

  static PaymentConfig _getDefaultConfig() {
    return PaymentConfig.defaultSandbox();
  }

  static Future<void> initialize() async {
    try {
      await getConfig(forceRefresh: true);
    } catch (e) {}
  }
}