import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';

/// Handles deep links from MarzPay after a payment attempt.
///
/// The Edge Function sets return_url to:
///   muksconnect://payment-result?payment_id=<uuid>
///
/// MarzPay may also append a `status` query parameter when redirecting back.
class MarzPayCallbackHandler {
  static final AppLinks _appLinks = AppLinks();
  static Stream<Map<String, String?>>? _deepLinkStream;

/// Stream of payment callback payloads: `{payment_id, status}`.
  static Stream<Map<String, String?>> get deepLinkStream {
    _deepLinkStream ??= _appLinks.uriLinkStream.map(_parseUri);
    return _deepLinkStream!;
  }

  static Future<Map<String, String?>?> getInitialLink() async {
    final uri = await _appLinks.getInitialLink();
    if (uri == null) return null;
    return _parseUri(uri);
  }

  static Map<String, String?> _parseUri(Uri uri) {
    return {
      'payment_id': uri.queryParameters['payment_id'],
      'status': uri.queryParameters['status'],
      // Legacy / fallback keys MarzPay may append
      'reference': uri.queryParameters['reference'] ?? uri.queryParameters['tx_ref'],
    };
  }

  static Future<void> handlePaymentResult(
    BuildContext context,
    Map<String, String?> callbackData,
  ) async {
    final paymentId = callbackData['payment_id'];
    final status = callbackData['status'];

    final message = status == null
        ? (paymentId != null
            ? 'Payment processing… (id: $paymentId)'
            : 'Payment callback received.')
        : status.toLowerCase() == 'success'
            ? 'Payment succeeded! (id: $paymentId)'
            : status.toLowerCase() == 'failed'
                ? 'Payment failed. Please try again.'
                : 'Payment status: $status';

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
