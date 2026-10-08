import 'package:flutter/material.dart';
import 'package:muks_connect/services/auth_service.dart' show AuthService;
import 'package:muks_connect/services/auth_provider.dart' show AuthProvider;
import 'package:muks_connect/services/data_service.dart' show DataService;
import 'package:muks_connect/services/backend_service.dart';
import 'package:muks_connect/services/messaging_service.dart';
import 'package:muks_connect/services/notification_service.dart';
import 'package:muks_connect/services/admin_service.dart';
import 'package:muks_connect/services/marzpay_callback_handler.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';
import 'constants/app_theme.dart';
import 'constants/supabase_config.dart';
import 'constants/backend_config.dart';

// Screens imports
import 'screens/onboarding_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/role_selection_screen.dart';
import 'screens/home_dashboard_screen.dart';
import 'screens/provider_list_screen.dart';
import 'screens/technician_dashboard_screen.dart';
import 'screens/technician_profile_screen.dart';
import 'screens/service_request_screen.dart';
import 'screens/booking_tracking_screen.dart';
import 'screens/payments_screen.dart';
import 'screens/user_profile_screen.dart';
import 'screens/era_verification_screen.dart';
import 'screens/communication_screens.dart';
import 'screens/admin/admin_dashboard_screen.dart';
import 'screens/terms_and_conditions_screen.dart';
import 'screens/privacy_policy_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (SupabaseConfig.isConfigured) {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      anonKey: SupabaseConfig.publishableKey,
    );
  } else {
    debugPrint('Supabase not configured. Falling back to mock mode.');
  }

  final initialPaymentResult = await MarzPayCallbackHandler.getInitialLink();

  runApp(
    MultiProvider(
      providers: [
        Provider<AuthService>(create: (_) => AuthService()),
        ChangeNotifierProvider<AuthProvider>(
          create: (context) {
            final authService = context.read<AuthService>();
            final authProvider = AuthProvider(authService);
            authProvider.initializeAuth();
            return authProvider;
          },
        ),
        ChangeNotifierProvider<DataService>(
          create: (_) => DataService(),
        ),
        // Backend services — only meaningful when Supabase is configured.
        // In mock mode the providers still exist but are never called.
        Provider<PaymentService>(
          create: (_) => PaymentService(
            supabase: SupabaseConfig.isConfigured
                ? Supabase.instance.client
                : Supabase.instance.client, // safe after initialize; mock service handles null session
            functionUrl: BackendConfig.paymentFunctionUrl,
          ),
          lazy: true,
        ),
        Provider<WalletService>(
          create: (_) => WalletService(
            supabase: SupabaseConfig.isConfigured
                ? Supabase.instance.client
                : Supabase.instance.client,
          ),
          lazy: true,
        ),
        Provider<WithdrawalService>(
          create: (_) => WithdrawalService(
            supabase: SupabaseConfig.isConfigured
                ? Supabase.instance.client
                : Supabase.instance.client,
            functionUrl: BackendConfig.withdrawalFunctionUrl,
          ),
          lazy: true,
        ),
        Provider<JobService>(
          create: (_) => JobService(
            supabase: SupabaseConfig.isConfigured
                ? Supabase.instance.client
                : Supabase.instance.client,
          ),
          lazy: true,
        ),
        Provider<VerificationService>(
          create: (_) => VerificationService(
            supabase: SupabaseConfig.isConfigured
                ? Supabase.instance.client
                : Supabase.instance.client,
          ),
          lazy: true,
        ),
        Provider<ReviewService>(
          create: (_) => ReviewService(
            supabase: SupabaseConfig.isConfigured
                ? Supabase.instance.client
                : Supabase.instance.client,
          ),
          lazy: true,
        ),
        Provider<MessagingService>(
          create: (_) => MessagingService(
            supabase: SupabaseConfig.isConfigured
                ? Supabase.instance.client
                : Supabase.instance.client,
          ),
          lazy: true,
        ),
        Provider<NotificationService>(
          create: (_) => NotificationService(
            supabase: SupabaseConfig.isConfigured
                ? Supabase.instance.client
                : Supabase.instance.client,
          ),
          lazy: true,
        ),
        Provider<AdminService>(
          create: (_) => AdminService(
            supabase: SupabaseConfig.isConfigured
                ? Supabase.instance.client
                : Supabase.instance.client,
          ),
          lazy: true,
        ),
      ],
      child: MuksConnectApp(initialPaymentResult: initialPaymentResult),
    ),
  );
}

class MuksConnectApp extends StatefulWidget {
  final Map<String, String?>? initialPaymentResult;

  const MuksConnectApp({super.key, this.initialPaymentResult});

  @override
  State<MuksConnectApp> createState() => _MuksConnectAppState();
}

class _MuksConnectAppState extends State<MuksConnectApp> {
  @override
  void initState() {
    super.initState();
    if (widget.initialPaymentResult != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        MarzPayCallbackHandler.handlePaymentResult(context, widget.initialPaymentResult!);
      });
    }

    MarzPayCallbackHandler.deepLinkStream.listen((result) {
      if (!mounted) return;
      MarzPayCallbackHandler.handlePaymentResult(context, result);
    });
  }

  @override
  Widget build(BuildContext context) {
    
    return MaterialApp(
      title: 'MUKS CONNECT',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.light,
          primary: AppColors.primary,
          secondary: AppColors.secondary,
          surface: AppColors.background,
        ),
        fontFamily: 'Inter',
        scaffoldBackgroundColor: AppColors.background,
      ),
      home: const SplashScreen(),
      routes: {
        '/onboarding': (context) => const OnboardingScreen(),
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/role-selection': (context) => const RoleSelectionScreen(),
        '/era-verification': (context) => const EraVerificationScreen(),
        '/home': (context) => const HomeDashboardScreen(),
        '/provider-list': (context) => const ProviderListScreen(),
        '/technician-dashboard': (context) => const TechnicianDashboardScreen(),
        '/technician-profile': (context) => const TechnicianProfileScreen(),
        '/service-request': (context) => const ServiceRequestScreen(),
        '/bookings': (context) => const BookingTrackingScreen(),
        '/earnings': (context) => const PaymentsScreen(),
        '/profile': (context) => const UserProfileScreen(),
        '/messages': (context) => const MessagesScreen(),
        '/notifications': (context) => const NotificationsScreen(),
        '/support': (context) => const SupportScreen(),
        '/admin': (context) => const AdminDashboardScreen(),
        '/terms': (context) => const TermsAndConditionsScreen(),
        '/privacy': (context) => const PrivacyPolicyScreen(),
      },
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late VideoPlayerController _controller;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _initializeVideo();
    _navigateAfterDelay();
  }

  void _initializeVideo() async {
    _controller = VideoPlayerController.asset('assets/videos/animation.mp4');
    try {
      await _controller.initialize();
      await _controller.setLooping(true);
      await _controller.setVolume(0.0); // Ensure silent play
      await _controller.play();
      if (mounted) {
        setState(() {
          _isInitialized = true;
        });
      }
    } catch (e) {
      debugPrint("Error initializing video player: $e");
    }
  }

  void _navigateAfterDelay() async {
    // Show splash screen for 4 seconds so the user can enjoy the premium animation
    await Future.delayed(const Duration(seconds: 4));
    if (mounted) {
      final authProvider = context.read<AuthProvider>();
      if (authProvider.isAuthenticated) {
        final role = authProvider.user?.role;
        if (role == 'admin') {
          Navigator.of(context).pushReplacementNamed('/admin');
        } else if (role == 'technician' || role == 'electrician' || role == 'engineer') {
          Navigator.of(context).pushReplacementNamed('/technician-dashboard');
        } else {
          Navigator.of(context).pushReplacementNamed('/home');
        }
      } else {
        Navigator.of(context).pushReplacementNamed('/onboarding');
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Stack(
        children: [
          // Video background (kept in case the premium animation is available)
          if (_isInitialized)
            SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _controller.value.size.width,
                  height: _controller.value.size.height,
                  child: VideoPlayer(_controller),
                ),
              ),
            ),

          // Semi-transparent overlay to match the design's deep blue background
          Container(
            color: AppColors.primary.withValues(alpha: 0.95),
          ),

          // Centered card-style logo + title to match the provided mockup
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // White rounded card containing the logo (like the mockup)
                Container(
                  padding: const EdgeInsets.all(20.0),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18.0),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Image.asset(
                    'assets/images/app_logo.png',
                    width: 96,
                    height: 96,
                    fit: BoxFit.contain,
                  ),
                ),

                const SizedBox(height: 18),

                Text(
                  'MUKS CONNECT',
                  style: AppTextStyles.displayMedium.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 8),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28.0),
                  child: Text(
                    "Connecting Uganda's Verified Electrical Professionals",
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: Colors.white70,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),

                const SizedBox(height: 28),

                // Small white loading indicator to mirror the mockup's subtle spinner
                SizedBox(
                  width: 36,
                  height: 36,
                  child: CircularProgressIndicator(
                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                    strokeWidth: 2.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
