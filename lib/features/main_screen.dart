import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

// Import all screen files
import 'games/screens/games_screen.dart';
import 'home/screens/home_screen.dart';
import 'results/screens/results_screen.dart';
import 'transactions/screens/transactions_screen.dart';
import 'profile/screens/profile_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({Key? key}) : super(key: key);

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  
  // Flag to track if we've already shown the deposit notification
  bool _hasShownDepositNotification = false;

  // List of screens with each providing a unique key
  final List<Widget> _screens = [
    const HomeScreen(showBottomNav: false, key: PageStorageKey('home')),
    const GamesScreen(showBottomNav: false, key: PageStorageKey('games')),
    const ResultsScreen(showBottomNav: false, key: PageStorageKey('results')),
  ];

  // PageStorage maintains the state of each screen when switching
  final PageStorageBucket _bucket = PageStorageBucket();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Check if we have arguments for initial tab
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args != null) {
      if (args is int && args >= 0 && args < _screens.length) {
        setState(() {
          _selectedIndex = args;
        });
      } else if (args is Map<String, dynamic>) {
        // Handle map arguments
        if (args.containsKey('initialTab')) {
          final initialTab = args['initialTab'];
          if (initialTab is int && initialTab >= 0 && initialTab < _screens.length) {
            setState(() {
              _selectedIndex = initialTab;
            });
          }
        }
        
        // Handle showDeposit parameter - only show notification once
        if (args.containsKey('showDeposit') && 
            args['showDeposit'] == true && 
            !_hasShownDepositNotification) {
          // Ensure we're on the home tab
          setState(() {
            _selectedIndex = 0; // Home tab
          });
          
          // Mark that we've shown the notification
          _hasShownDepositNotification = true;
          
          // Show a temporary notification that deposit section is open
          WidgetsBinding.instance.addPostFrameCallback((_) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Opening deposit section...'),
                duration: Duration(seconds: 2),
              ),
            );
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      body: PageStorage(
        bucket: _bucket,
        child: _screens[_selectedIndex],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFF0059E6),
        unselectedItemColor: Colors.grey,
        backgroundColor: Colors.white,
        elevation: 0,
        items: [
          BottomNavigationBarItem(
            icon: SvgPicture.asset(
              'assets/icons/homeicon.svg',
              width: 24,
              height: 24,
              colorFilter: const ColorFilter.mode(Colors.grey, BlendMode.srcIn),
            ),
            activeIcon: SvgPicture.asset(
              'assets/icons/homeicon.svg',
              width: 24,
              height: 24,
              colorFilter:
                  const ColorFilter.mode(Color(0xFF0059E6), BlendMode.srcIn),
            ),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: SvgPicture.asset(
              'assets/icons/gameicon.svg',
              width: 24,
              height: 24,
              colorFilter: const ColorFilter.mode(Colors.grey, BlendMode.srcIn),
            ),
            activeIcon: SvgPicture.asset(
              'assets/icons/gameicon.svg',
              width: 24,
              height: 24,
              colorFilter:
                  const ColorFilter.mode(Color(0xFF0059E6), BlendMode.srcIn),
            ),
            label: 'Games',
          ),
          BottomNavigationBarItem(
            icon: SvgPicture.asset(
              'assets/icons/resultsicon.svg',
              width: 24,
              height: 24,
              colorFilter: const ColorFilter.mode(Colors.grey, BlendMode.srcIn),
            ),
            activeIcon: SvgPicture.asset(
              'assets/icons/resultsicon.svg',
              width: 24,
              height: 24,
              colorFilter:
                  const ColorFilter.mode(Color(0xFF0059E6), BlendMode.srcIn),
            ),
            label: 'Results',
          ),
        ],
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
      ),
    );
  }
}
