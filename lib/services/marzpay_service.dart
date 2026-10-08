import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../constants/marzpay_config.dart';

class MarzPayService {
  static Future<void> launchHostedCheckout({
    required int amount,
    required String customerName,
    required String phone,
    required String description,
    required String mode,
  }) async {
    final uri = Uri.parse(
      '${MarzPayConfig.checkoutUrl}/checkout?'
      'merchant=${MarzPayConfig.merchantId}'
      '&amount=${amount.toString()}'
      '&currency=UGX'
      '&customer_name=${Uri.encodeComponent(customerName)}'
      '&customer_phone=${Uri.encodeComponent(phone.replaceAll(RegExp(r'\D'), ''))}'
      '&description=${Uri.encodeComponent(description)}'
      '&mode=${Uri.encodeComponent(mode)}',
    );

    final launched = await launchUrl(
      uri,
      mode: LaunchMode.inAppWebView,
      webOnlyWindowName: 'marzpay-checkout',
    );

    if (!launched) {
      throw Exception('Could not open MarzPay checkout page.');
    }
  }

  static Future<Map<String, dynamic>> createPaymentIntent({
    required int amount,
    required String phone,
    required String customerName,
    required String description,
  }) async {
    if (!MarzPayConfig.isConfigured) {
      throw Exception('MarzPay not configured. Set MARZPAY_API_KEY, MARZPAY_API_SECRET, and MARZPAY_MERCHANT_ID.');
    }

    final authHeader = MarzPayConfig.basicAuthHeader.isNotEmpty
        ? MarzPayConfig.basicAuthHeader
        : 'Basic ${base64Encode(utf8.encode('${MarzPayConfig.apiKey}:${MarzPayConfig.apiSecret}'))}';

    final response = await http.post(
      Uri.parse('${MarzPayConfig.checkoutUrl}/api/v1/collections'),
      headers: {
        'Authorization': authHeader,
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({
        'merchant_id': MarzPayConfig.merchantId,
        'amount': amount,
        'currency': 'UGX',
        'customer_name': customerName,
        'customer_phone': phone,
        'description': description,
        'provider': 'mobile_money',
      }),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }

    throw Exception('MarzPay payment intent failed: ${response.statusCode} ${response.body}');
  }
}
