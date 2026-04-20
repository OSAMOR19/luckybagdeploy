import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/services/api_service.dart';

class ProfileModal extends StatefulWidget {
  const ProfileModal({Key? key}) : super(key: key);

  @override
  State<ProfileModal> createState() => _ProfileModalState();
}

class _ProfileModalState extends State<ProfileModal> {
  bool pushNotifications = true;
  bool darkMode = false;
  bool copyReferralCode = false;
  UserProfile? _userProfile;
  bool _isLoading = true;
  final ApiService _apiService = ApiService();

  // Wallet balance data
  double _walletBalance = 0.0;
  bool _balanceLoading = true;
  String? _balanceError;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
    _loadWalletBalance();
  }

  Future<void> _loadUserProfile() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (!authProvider.isLoggedIn) {
        setState(() {
          _isLoading = false;
        });
        return;
      }

      // Make sure the API service has the token
      if (authProvider.token != null) {
        _apiService.setAuthToken(authProvider.token!);
      }

      final profile = await _apiService.getUserProfile();
      setState(() {
        _userProfile = profile;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Load wallet balance from dedicated endpoint
  Future<void> _loadWalletBalance() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (!authProvider.isLoggedIn) {
        setState(() {
          _balanceLoading = false;
        });
        return;
      }

      // Make sure the API service has the token
      if (authProvider.token != null) {
        _apiService.setAuthToken(authProvider.token!);
      }

      final balance = await _apiService.getWalletBalance();
      setState(() {
        _walletBalance = balance;
        _balanceLoading = false;
        _balanceError = null;
      });
    } catch (e) {
      setState(() {
        _balanceError = e.toString();
        _balanceLoading = false;
      });
    }
  }

  // Get user initials for avatar
  String get _userInitials {
    if (_userProfile != null) {
      final firstName = _userProfile!.firstName;
      final lastName = _userProfile!.lastName;
      return '${firstName.isNotEmpty ? firstName[0] : ''}${lastName.isNotEmpty ? lastName[0] : ''}';
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar at the top
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Profile header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      _userInitials,
                      style: const TextStyle(
                        color: Colors.blue,
                        fontWeight: FontWeight.bold,
                        fontSize: 24,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _userProfile?.fullname ?? '',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _userProfile?.formattedPhoneNumber ?? '',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Settings section
              const Text(
                'Settings',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 16),

              // Push notifications
              _buildSettingItem(
                'Push Notifications',
                'assets/icons/pushnotificationicon.svg',
                Switch(
                  value: pushNotifications,
                  onChanged: (value) {
                    setState(() {
                      pushNotifications = value;
                    });
                  },
                  activeColor: Colors.blue,
                ),
              ),

              // Dark mode
              _buildSettingItem(
                'Dark Mode',
                'assets/icons/darkmodeicon.svg',
                Switch(
                  value: darkMode,
                  onChanged: (value) {
                    setState(() {
                      darkMode = value;
                    });
                  },
                  activeColor: Colors.blue,
                ),
              ),

              const SizedBox(height: 24),

              // Actions section
              const Text(
                'Actions',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 16),

              // Transaction history
              _buildActionItem(
                'Transaction History',
                'assets/icons/transactionhistoryicon.svg',
                () {
                  Navigator.pushReplacementNamed(context, '/transactions');
                },
              ),

              // Contact support
              _buildActionItem(
                'Contact Support',
                'assets/icons/contactsupporticon.svg',
                () {
                  // Handle contact support
                },
              ),

              // Logout
              _buildActionItem(
                'Logout',
                'assets/icons/logouticon.svg',
                () {
                  // Handle logout
                },
                textColor: Colors.red,
                iconColor: Colors.red,
              ),

              const SizedBox(height: 24),

              // View full profile button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pushReplacementNamed(context, '/profile');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E293B),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'View Full Profile',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Helper method to build setting items
  Widget _buildSettingItem(String title, String iconPath, Widget trailing) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Row(
        children: [
          SvgPicture.asset(
            iconPath,
            height: 24,
            width: 24,
            color: Colors.grey[700],
          ),
          const SizedBox(width: 16),
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
            ),
          ),
          const Spacer(),
          trailing,
        ],
      ),
    );
  }

  // Helper method to build action items
  Widget _buildActionItem(String title, String iconPath, VoidCallback onTap,
      {Color? textColor, Color? iconColor}) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 16.0),
        child: Row(
          children: [
            SvgPicture.asset(
              iconPath,
              height: 24,
              width: 24,
              color: iconColor ?? Colors.grey[700],
            ),
            const SizedBox(width: 16),
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                color: textColor,
              ),
            ),
            const Spacer(),
            Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: Colors.grey[400],
            ),
          ],
        ),
      ),
    );
  }
}
