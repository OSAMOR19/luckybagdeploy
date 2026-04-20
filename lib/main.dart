import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'core/routes/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'core/services/cache_service.dart';
import 'core/services/session_service.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/auth/providers/user_provider.dart';
import 'features/games/providers/games_provider.dart';
import 'features/games/providers/tickets_provider.dart';
import 'features/games/providers/winners_provider.dart';
import 'features/wallet/providers/wallet_provider.dart';
import 'features/transactions/providers/transactions_provider.dart';
import 'features/transactions/providers/simple_transactions_provider.dart';
import 'features/onboarding/providers/onboarding_provider.dart';
import 'platform_config.dart'; // Import the platform-specific configuration

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Configure platform-specific plugins
  configurePlatformSpecificPlugins();

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  final SessionService _sessionService = SessionService();
  final CacheService _cacheService = CacheService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    if (kDebugMode) {
      print('App lifecycle changed to: $state');
    }

    switch (state) {
      case AppLifecycleState.resumed:
        // App came to foreground - check session validity
        _checkSessionOnResume();
        break;
      case AppLifecycleState.paused:
        // App went to background - extend session if user is active
        _handleAppPaused();
        break;
      case AppLifecycleState.detached:
        // App is about to be terminated - clear cache to free memory
        _cacheService.clearAllCache();
        if (kDebugMode) {
          print('App detached - Cache cleared');
        }
        break;
      case AppLifecycleState.inactive:
        // App is inactive (e.g., receiving a phone call)
        break;
      case AppLifecycleState.hidden:
        // App is hidden (Android only)
        break;
    }
  }

  // Check session validity when app resumes
  Future<void> _checkSessionOnResume() async {
    try {
      final isSessionValid = await _sessionService.isSessionValid();
      if (kDebugMode) {
        print(
            'Session check on resume: ${isSessionValid ? 'Valid' : 'Expired'}');
      }

      // If session is expired, we'll let the AuthProvider handle it
      // The AuthProvider will clear the state and redirect to login
    } catch (e) {
      if (kDebugMode) {
        print('Error checking session on resume: $e');
      }
    }
  }

  // Handle app paused - extend session if user was recently active
  Future<void> _handleAppPaused() async {
    try {
      // Only extend session if it's still valid
      final isSessionValid = await _sessionService.isSessionValid();
      if (isSessionValid) {
        // Extend session to give user more time
        await _sessionService.extendSession();
        if (kDebugMode) {
          print('Session extended on app pause');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error handling app pause: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) {
            final authProvider = AuthProvider();
            // Initialize auth state from session service
            if (kDebugMode) {
              print('Initializing AuthProvider...');
            }
            // Don't await here as it's in the create function
            // The initAuthState will be called and the provider will be created
            // The transactions screen will wait for it to be ready
            authProvider.initAuthState();
            return authProvider;
          },
        ),
        ChangeNotifierProvider(
          create: (_) {
            if (kDebugMode) {
              print('Creating GamesProvider...');
            }
            final gamesProvider = GamesProvider();
            // Initialize Lucky Bag games on app start
            gamesProvider.initializeLuckyBagGames();
            return gamesProvider;
          },
        ),
        ChangeNotifierProvider(
          create: (_) {
            if (kDebugMode) {
              print('Creating WalletProvider...');
            }
            return WalletProvider();
          },
        ),
        ChangeNotifierProvider(
          create: (_) {
            if (kDebugMode) {
              print('Creating UserProvider...');
            }
            return UserProvider();
          },
        ),
        ChangeNotifierProvider(
          create: (_) {
            if (kDebugMode) {
              print('Creating TicketsProvider...');
            }
            return TicketsProvider();
          },
        ),
        ChangeNotifierProvider(
          create: (_) {
            if (kDebugMode) {
              print('Creating WinnersProvider...');
            }
            return WinnersProvider();
          },
        ),
        ChangeNotifierProvider(
          create: (_) {
            if (kDebugMode) {
              print('Creating TransactionsProvider...');
            }
            return TransactionsProvider();
          },
        ),
        ChangeNotifierProvider(
          create: (_) {
            if (kDebugMode) {
              print('Creating SimpleTransactionsProvider...');
            }
            return SimpleTransactionsProvider();
          },
        ),
        ChangeNotifierProvider(
          create: (_) {
            if (kDebugMode) {
              print('Creating OnboardingProvider...');
            }
            return OnboardingProvider(true); // Default to showing onboarding
          },
        ),
      ],
      child: MaterialApp(
        title: 'Lucky Bag',
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.light, // Force light theme always
        routes: AppRoutes.routes,
        initialRoute: AppRoutes.splash,
        onGenerateRoute: AppRoutes.generateRoute,
      ),
    );
  }
}
