import 'dart:async';
import 'dart:ui' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/constants.dart';
import 'core/theme.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/ecommerce_store_provider.dart';
import 'screens/admin_dashboard_screen.dart';
import 'screens/checkout_screen.dart';
import 'screens/help_legal_screen.dart';
import 'screens/login_screen.dart';
import 'screens/my_listings_screen.dart';
import 'screens/payment_details_screen.dart';
import 'screens/product_detail_screen.dart';
import 'screens/splash_screen.dart';
import 'widgets/main_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Keep decoded image memory strictly bounded for iOS Safari / low-RAM phones
  PaintingBinding.instance.imageCache.maximumSize = 40;
  PaintingBinding.instance.imageCache.maximumSizeBytes = 25 << 20;
  SystemChrome.setSystemUIOverlayStyle(
    SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: AppColors.background,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  await Supabase.initialize(
    url: AppConstants.supabaseUrl,
    publishableKey: AppConstants.publicAnonKey,
  );
  bool initialLightMode = false;
  try {
    final prefs = await SharedPreferences.getInstance();
    initialLightMode = prefs.getBool('loopkos_light_mode') ?? false;
  } catch (_) {}
  AppColors.isLight = initialLightMode;
  runApp(LoopKosApp(initialLightMode: initialLightMode));
}

class LoopKosApp extends StatelessWidget {
  final bool initialLightMode;

  const LoopKosApp({super.key, this.initialLightMode = false});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(
          create: (_) =>
              EcommerceStoreProvider(initialLightMode: initialLightMode),
        ),
      ],
      child: Builder(
        builder: (context) {
          final isLight = context.watch<EcommerceStoreProvider>().isLightMode;
          AppColors.isLight = isLight;
          return MaterialApp(
            title: 'LoopKos',
            debugShowCheckedModeBanner: false,
            theme: isLight ? AppTheme.lightTheme() : AppTheme.darkTheme(),
            scrollBehavior: const MaterialScrollBehavior().copyWith(
              dragDevices: {
                PointerDeviceKind.touch,
                PointerDeviceKind.mouse,
                PointerDeviceKind.trackpad,
                PointerDeviceKind.stylus,
              },
            ),
            home: const AuthGate(),
            onGenerateRoute: (settings) {
              switch (settings.name) {
                case '/home':
                  return MaterialPageRoute(builder: (_) => const MainShell(initialIndex: 0));
                case '/bundle':
                  return MaterialPageRoute(builder: (_) => const MainShell(initialIndex: 1));
                case '/product':
                  final id = settings.arguments?.toString() ?? '';
                  return MaterialPageRoute(builder: (_) => ProductDetailScreen(productId: id));
                case '/checkout':
                  return MaterialPageRoute(builder: (_) => const CheckoutScreen());
                case '/payment':
                  final id = settings.arguments?.toString() ?? '';
                  return MaterialPageRoute(builder: (_) => PaymentDetailsScreen(transactionId: id));
                case '/sell':
                  return MaterialPageRoute(builder: (_) => const MainShell(initialIndex: 2));
                case '/transactions':
                  return MaterialPageRoute(builder: (_) => const MainShell(initialIndex: 3));
                case '/profile':
                  return MaterialPageRoute(builder: (_) => const MainShell(initialIndex: 4));
                case '/my-listings':
                  return MaterialPageRoute(builder: (_) => const MyListingsScreen());
                case '/login':
                  return MaterialPageRoute(builder: (_) => const LoginScreen());
                case '/admin':
                  return MaterialPageRoute(builder: (_) => const AdminDashboardScreen());
                case '/help':
                  return MaterialPageRoute(builder: (_) => const HelpLegalScreen());
                default:
                  return MaterialPageRoute(builder: (_) => const AuthGate());
              }
            },
          );
        },
      ),
    );
  }
}

class AuthGate extends StatefulWidget {
  final Duration minSplashDuration;
  final bool? isLoadingOverride;
  final Widget? authenticatedChild;
  final Widget? unauthenticatedChild;

  const AuthGate({
    super.key,
    this.minSplashDuration = const Duration(milliseconds: 900),
    this.isLoadingOverride,
    this.authenticatedChild,
    this.unauthenticatedChild,
  });

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  Timer? _splashTimer;
  late bool _minHoldCompleted;

  @override
  void initState() {
    super.initState();
    // AuthProvider resolves null sessions synchronously before frame 1; holding
    // briefly prevents a single-frame flash after the native splash hands off.
    if (widget.minSplashDuration <= Duration.zero) {
      _minHoldCompleted = true;
    } else {
      _minHoldCompleted = false;
      _splashTimer = Timer(widget.minSplashDuration, () {
        if (!mounted) return;
        setState(() {
          _minHoldCompleted = true;
        });
      });
    }
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isLoading;
    final bool isAuthenticated;

    if (widget.isLoadingOverride != null) {
      isLoading = widget.isLoadingOverride!;
      isAuthenticated = widget.authenticatedChild != null;
    } else {
      final auth = context.watch<AuthProvider>();
      isLoading = auth.isLoading;
      isAuthenticated = auth.user != null;
    }

    if (isLoading || !_minHoldCompleted) {
      return const SplashScreen();
    }

    if (!isAuthenticated) {
      return widget.unauthenticatedChild ?? const MainShell();
    }

    return widget.authenticatedChild ?? const MainShell();
  }
}
