// File: lib/services/payment_gateway_service.dart
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

class PaymentGatewayService {
  PaymentGatewayService._();

  static String get _baseUrl {
    const configured = String.fromEnvironment('API_BASE_URL');
    if (configured.isNotEmpty) return configured;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8080';
    }
    return 'http://localhost:8080';
  }

  static Future<Uri> createSnapPayment({
    required String orderId,
    required int amount,
    required List items,
  }) async {
    late final http.Response response;
    try {
      response = await http
          .post(
            Uri.parse('$_baseUrl/api/payments/snap'),
            headers: {'content-type': 'application/json'},
            body: jsonEncode({
              'orderId': orderId,
              'amount': amount,
              'items': items,
            }),
          )
          .timeout(const Duration(seconds: 12));
    } on TimeoutException {
      throw Exception('Backend tidak merespons. Pastikan server kasir berjalan.');
    }
    final data = jsonDecode(response.body) as Map;
    if (response.statusCode != 201 || data['redirectUrl'] == null) {
      throw Exception(data['error'] ?? 'Tidak dapat memulai pembayaran.');
    }
    final redirect = Uri.tryParse(data['redirectUrl'] as String);
    if (redirect == null || redirect.scheme != 'https') {
      throw Exception('Alamat pembayaran dari gateway tidak valid.');
    }
    return redirect;
  }

  static Future<bool> openPaymentPage(Uri url) => launchUrl(
        url,
        mode: LaunchMode.externalApplication,
      );

  static Future<String> getStatus(String orderId) async {
    late final http.Response response;
    try {
      response = await http
          .get(Uri.parse('$_baseUrl/api/payments/$orderId'))
          .timeout(const Duration(seconds: 12));
    } on TimeoutException {
      throw Exception('Backend tidak merespons. Pastikan server kasir berjalan.');
    }
    final data = jsonDecode(response.body) as Map;
    if (response.statusCode != 200) {
      throw Exception(data['error'] ?? 'Tidak dapat mengecek status pembayaran.');
    }
    return data['status'] as String? ?? 'pending';
  }

  static Future<String> cancelPayment(String orderId) async {
    late final http.Response response;
    try {
      response = await http
          .post(
            Uri.parse('$_baseUrl/api/payments/$orderId/cancel'),
            headers: {'content-type': 'application/json'},
          )
          .timeout(const Duration(seconds: 12));
    } on TimeoutException {
      throw Exception('Backend tidak merespons. Pastikan server kasir berjalan.');
    }
    final data = jsonDecode(response.body) as Map;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(data['error'] ?? 'Tidak dapat membatalkan pembayaran.');
    }
    return data['status'] as String? ?? 'cancel';
  }
}