import 'supabase_config.dart';

class BackendConfig {
  // Supabase base URL (from environment or supabase_config.dart)
  static const String supabaseUrl = SupabaseConfig.url;

  // Edge Functions base URL (usually: {SUPABASE_URL}/functions/v1)
  static String get edgeFunctionsUrl => '$supabaseUrl/functions/v1';

  // Service endpoints — each URL includes the function name so requests
  // are routed correctly by the Supabase API Gateway.
  static String get paymentFunctionUrl => '$edgeFunctionsUrl/payment';
  static String get withdrawalFunctionUrl => '$edgeFunctionsUrl/withdrawal';

  // Environment flags
  static const bool isProduction = String.fromEnvironment('ENV') == 'production';
  static const bool enableDebugLogging = String.fromEnvironment('DEBUG') == 'true';

  // MarzPay configuration (for client-side deep linking and callbacks)
  // IMPORTANT: must match the return_url scheme in payment/index.ts and
  // the intent-filter / CFBundleURLTypes in the native manifests.
  static const String marzpayDeepLinkScheme = 'muksconnect';
  static const String marzpayCallbackPath = 'payment-result';

  // API request timeouts
  static const Duration apiTimeout = Duration(seconds: 30);
  static const Duration webhookTimeout = Duration(seconds: 60);

  // Retry configuration
  static const int maxRetries = 3;
  static const Duration retryDelay = Duration(seconds: 2);

  // Validation
  static const double minimumWithdrawalAmount = 10000; // 10,000 UGX
  static const double minimumPaymentAmount = 5000; // 5,000 UGX

  // Platform commission (as percentage, e.g., 0.10 = 10%)
  static const double platformCommissionRate = 0.10;

  // Wallet polling (for checking payment/withdrawal status)
  static const Duration walletPollInterval = Duration(seconds: 5);
  static const int maxWalletPolls = 24; // 2 minutes max polling

  /// Log debug message if debug mode is enabled
  static void debug(String message) {
    if (enableDebugLogging) {
      print('[MUKS-DEBUG] $message');
    }
  }

  /// Log error message
  static void error(String message, [dynamic error, StackTrace? stackTrace]) {
    print('[MUKS-ERROR] $message');
    if (error != null) print('[MUKS-ERROR] Error: $error');
    if (stackTrace != null) print('[MUKS-ERROR] StackTrace: $stackTrace');
  }

  /// Validate payment amount
  static bool isValidPaymentAmount(double amount) {
    return amount >= minimumPaymentAmount;
  }

  /// Validate withdrawal amount
  static bool isValidWithdrawalAmount(double amount) {
    return amount >= minimumWithdrawalAmount;
  }

  /// Calculate professional earning (after platform commission)
  static double calculateProfessionalEarning(double jobAmount) {
    return jobAmount * (1 - platformCommissionRate);
  }

  /// Calculate platform commission
  static double calculatePlatformCommission(double jobAmount) {
    return jobAmount * platformCommissionRate;
  }
}
