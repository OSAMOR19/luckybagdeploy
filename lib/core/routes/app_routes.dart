import 'package:flutter/material.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/signup_screen.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/home/screens/payment_webview_screen.dart';
import '../../features/home/screens/deposit_screen.dart';
import '../../features/wallet/screens/withdraw_screen.dart';
import '../../features/games/screens/games_screen.dart';
import '../../features/games/screens/game_webview_screen.dart';
import '../../features/onboarding/screens/onboarding_screen.dart';
import '../../features/splash/screens/splash_screen.dart';
import '../../features/transactions/screens/transactions_screen.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../features/results/screens/results_screen.dart';
import '../../features/main_screen.dart';
import '../../features/games/screens/lucky_bag_games_screen.dart';
import '../../features/games/screens/lucky_bag_screen.dart';
import '../../features/games/screens/ticket_screen.dart';
import '../../features/profile/screens/kyc_verification_screen.dart';

class AppRoutes {
  // Private constructor to prevent instantiation
  AppRoutes._();

  // Route names
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String home = '/home';
  static const String games = '/games';
  static const String gameWebView = '/game-webview';
  static const String paymentWebView = '/payment-webview';
  static const String deposit = '/deposit';
  static const String withdraw = '/withdraw';
  static const String results = '/results';
  static const String transactions = '/transactions';
  static const String profile = '/profile';
  static const String main = '/main';
  static const String luckyBag = '/lucky-bag';
  static const String luckyBagGames = '/lucky-bag-games';
  static const String ticket = '/ticket';
  static const String kycVerification = '/kyc-verification';

  // Route map
  static Map<String, WidgetBuilder> get routes => {
        splash: (context) => const SplashScreen(),
        onboarding: (context) => const OnboardingScreen(),
        login: (context) => const LoginScreen(),
        signup: (context) => const SignupScreen(),
        home: (context) => const HomeScreen(),
        games: (context) => const GamesScreen(),
        results: (context) => const ResultsScreen(showBottomNav: true),
        transactions: (context) => const TransactionsScreen(),
        profile: (context) => const ProfileScreen(),
        deposit: (context) => const DepositScreen(),
        withdraw: (context) => const WithdrawScreen(),
        main: (context) => const MainScreen(),
        luckyBag: (context) => const LuckyBagScreen(),
        luckyBagGames: (context) => const LuckyBagGamesScreen(),
        kycVerification: (context) => const KycVerificationScreen(),
      };

  // Named routes that require parameters
  static Route<dynamic>? generateRoute(RouteSettings settings) {
    if (settings.name == gameWebView) {
      final args = settings.arguments as Map<String, dynamic>;
      return MaterialPageRoute(
        builder: (context) => GameWebViewScreen(
          gameUrl: args['gameUrl'],
          gameTitle: args['gameTitle'],
        ),
      );
    } else if (settings.name == paymentWebView) {
      final args = settings.arguments as Map<String, dynamic>;
      return MaterialPageRoute(
        builder: (context) => PaymentWebViewScreen(
          checkoutUrl: args['checkoutUrl'],
          title: args['title'] ?? 'Payment',
        ),
      );
    } else if (settings.name == ticket) {
      final args = settings.arguments as Map<String, dynamic>;
      return MaterialPageRoute(
        builder: (context) => TicketScreen.fromArguments(args),
      );
    }
    return null;
  }
}
