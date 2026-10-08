class MarzPayConfig {
  static const String checkoutUrl = String.fromEnvironment(
    'MARZPAY_CHECKOUT_URL',
    defaultValue: 'https://wallet.wearemarz.com',
  );

  static const String apiKey = String.fromEnvironment(
    'MARZPAY_API_KEY',
    defaultValue: 'replace-with-marzpay-api-key',
  );

  static const String apiSecret = String.fromEnvironment(
    'MARZPAY_API_SECRET',
    defaultValue: 'replace-with-marzpay-api-secret',
  );

  static const String basicAuthHeader = String.fromEnvironment(
    'MARZPAY_BASIC_AUTH',
    defaultValue: '',
  );

  static const String merchantId = String.fromEnvironment(
    'MARZPAY_MERCHANT_ID',
    defaultValue: '789658',
  );

  static const String callbackUrl = String.fromEnvironment(
    'MARZPAY_CALLBACK_URL',
    defaultValue: 'muksconnect://payment-result',
  );

  /// Returns true when real MarzPay credentials have been injected via
  /// --dart-define at build time. The checkout URL default is intentionally
  /// kept as the production URL, so only API key/secret are checked.
  static bool get isConfigured =>
      apiKey != 'replace-with-marzpay-api-key' &&
      apiSecret != 'replace-with-marzpay-api-secret';
}
