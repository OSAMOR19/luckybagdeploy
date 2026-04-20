import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import '../../../core/services/api_service.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/routes/app_routes.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../../wallet/providers/wallet_provider.dart';
import '../../auth/providers/user_provider.dart';
import 'forgot_pin_screen.dart';

class ProfileScreen extends StatefulWidget {
  final bool showBottomNav;

  const ProfileScreen({
    Key? key,
    this.showBottomNav = true,
  }) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool pushNotifications = true;
  bool darkMode = false;
  bool copyReferralCode = false;

  @override
  void initState() {
    super.initState();
    // Use UserProvider for user profile
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (userProvider.userProfile == null && !userProvider.isLoading) {
      userProvider.fetchUserProfile(authToken: authProvider.token);
    }
    // Use WalletProvider for balance
    final walletProvider = Provider.of<WalletProvider>(context, listen: false);
    if (walletProvider.balance == 0.0 && !walletProvider.isLoading) {
      walletProvider.fetchBalance(authToken: authProvider.token);
    }
  }

  // Get user initials for avatar
  String get _userInitials {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    return userProvider.userInitials;
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () {
            // Check if there's a page to pop to
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              // If we can't pop, navigate to home as fallback
              Navigator.of(context).pushReplacementNamed('/home');
            }
          },
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Text(
                _userInitials,
                style: const TextStyle(
                  color: Colors.blue,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
            const Spacer(),
            const Text(
              'Profile',
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
                fontSize: 24,
              ),
            ),
            const Spacer(),
            Stack(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.notifications_outlined,
                        color: Colors.black, size: 22),
                    onPressed: () {
                      // Handle notifications
                    },
                  ),
                ),
                Positioned(
                  right: 10,
                  top: 10,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      color: Colors.amber,
                      shape: BoxShape.circle,
                    ),
                    constraints:
                        const BoxConstraints(minWidth: 16, minHeight: 16),
                    child: const Text(
                      '3',
                      style: TextStyle(
                          fontSize: 10,
                          color: Colors.white,
                          fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      body: userProvider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : userProvider.error != null
              ? _buildErrorWidget()
              : _buildProfileContent(),
    );
  }

  Widget _buildErrorWidget() {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Error loading profile: ${userProvider.error}',
            style: const TextStyle(color: Colors.red),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              final authProvider =
                  Provider.of<AuthProvider>(context, listen: false);
              userProvider.fetchUserProfile(
                  forceRefresh: true, authToken: authProvider.token);
            },
            child: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileContent() {
    final walletProvider = Provider.of<WalletProvider>(context);
    final userProvider = Provider.of<UserProvider>(context);
    return RefreshIndicator(
      onRefresh: () async {
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        await userProvider.refreshUserProfile(authToken: authProvider.token);
        await walletProvider.refreshBalance(authToken: authProvider.token);
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Profile Avatar with Initials
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    _userInitials,
                    style: const TextStyle(
                      color: Colors.blue,
                      fontWeight: FontWeight.bold,
                      fontSize: 36,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // User Name
              Text(
                userProvider.userProfile?.fullname ?? 'User',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),

              // Phone Number
              Text(
                userProvider.userProfile?.formattedPhoneNumber ?? '',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 8),

              // Email
              Text(
                userProvider.userProfile?.email ?? '',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 8),

              // User ID
              // Container(
              //   padding:
              //       const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              //   decoration: BoxDecoration(
              //     color: Colors.blue.withOpacity(0.1),
              //     borderRadius: BorderRadius.circular(8),
              //   ),
              //   child: Text(
              //     'ID: ${userProvider.userProfile?.uid ?? ''}',
              //     style: TextStyle(
              //       fontSize: 14,
              //       color: Colors.blue[700],
              //       fontWeight: FontWeight.w500,
              //     ),
              //   ),
              // ),
              const SizedBox(height: 8),

              // Verification Status
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: (userProvider.userProfile?.isVerified ?? false)
                          ? Colors.green.withOpacity(0.1)
                          : Colors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          (userProvider.userProfile?.isVerified ?? false)
                              ? Icons.verified
                              : Icons.pending,
                          size: 16,
                          color: (userProvider.userProfile?.isVerified ?? false)
                              ? Colors.green
                              : Colors.orange,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          (userProvider.userProfile?.isVerified ?? false)
                              ? 'Verified'
                              : 'Pending',
                          style: TextStyle(
                            fontSize: 12,
                            color:
                                (userProvider.userProfile?.isVerified ?? false)
                                    ? Colors.green
                                    : Colors.orange,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: (userProvider.userProfile?.emailVerified ?? false)
                          ? Colors.green.withOpacity(0.1)
                          : Colors.grey.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          (userProvider.userProfile?.emailVerified ?? false)
                              ? Icons.email
                              : Icons.email_outlined,
                          size: 16,
                          color:
                              (userProvider.userProfile?.emailVerified ?? false)
                                  ? Colors.green
                                  : Colors.grey,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Email',
                          style: TextStyle(
                            fontSize: 12,
                            color: (userProvider.userProfile?.emailVerified ??
                                    false)
                                ? Colors.green
                                : Colors.grey,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Wallet Balance
              // Container(
              //   padding:
              //       const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              //   decoration: BoxDecoration(
              //     color: Colors.green.withOpacity(0.1),
              //     borderRadius: BorderRadius.circular(16),
              //   ),
              //   child: walletProvider.isLoading
              //       ? const SizedBox(
              //           height: 18,
              //           child: Center(
              //             child: SizedBox(
              //               width: 16,
              //               height: 16,
              //               child: CircularProgressIndicator(
              //                 strokeWidth: 2,
              //                 valueColor:
              //                     AlwaysStoppedAnimation<Color>(Colors.green),
              //               ),
              //             ),
              //           ),
              //         )
              //       : Text(
              //           'Balance: ₦${walletProvider.balance.toStringAsFixed(2)}',
              //           style: const TextStyle(
              //             fontSize: 18,
              //             fontWeight: FontWeight.bold,
              //             color: Colors.green,
              //           ),
              //         ),
              // ),
              const SizedBox(height: 16),

              // Edit Profile Button
              ElevatedButton(
                onPressed: () {
                  _showEditProfileModal(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E293B),
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Edit Profile',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              // Continue with the rest of your existing UI...
              const SizedBox(height: 24),

              // Actions Section
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Actions',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.normal,
                    color: Colors.grey.shade800,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.shade200,
                      blurRadius: 10,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    _buildActionItem(
                      'Transaction History',
                      'assets/icons/transactionhistoryicon.svg',
                      () {
                        // Handle transaction history action
                        Navigator.pushNamed(context, AppRoutes.transactions);
                      },
                    ),
                    Divider(height: 1, color: Colors.grey.shade200),
                    _buildActionItem(
                      'KYC Verification',
                      'assets/icons/kycverficationicon.svg',
                      () {
                        // Handle KYC verification action
                        _handleKycVerification();
                      },
                    ),
                    Divider(height: 1, color: Colors.grey.shade200),
                    _buildActionItem(
                      'Change PIN',
                      'assets/icons/chnagepinicon.svg',
                      () {
                        // Handle change PIN action
                        _handleChangePin();
                      },
                    ),
                    Divider(height: 1, color: Colors.grey.shade200),
                    _buildActionItem(
                      'Contact Support',
                      'assets/icons/contactsupporticon.svg',
                      () {
                        // Handle contact support action
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Preferences Section
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Preferences',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.normal,
                    color: Colors.grey.shade800,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.shade200,
                      blurRadius: 10,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    _buildToggleItem(
                      'Push Notifications',
                      'assets/icons/pushnotificationicon.svg',
                      pushNotifications,
                      (value) {
                        setState(() {
                          pushNotifications = value;
                        });
                      },
                    ),
                    // Divider(height: 1, color: Colors.grey.shade200),
                    // _buildToggleItem(
                    //   'Dark Mode',
                    //   'assets/icons/darkmodeicon.svg',
                    //   darkMode,
                    //   (value) {
                    //     setState(() {
                    //       darkMode = value;
                    //     });
                    //   },
                    // ),
                    Divider(height: 1, color: Colors.grey.shade200),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      child: Row(
                        children: [
                          SvgPicture.asset(
                            'assets/icons/copycodeicon.svg',
                            width: 24,
                            height: 24,
                          ),
                          const SizedBox(width: 16),
                          const Text(
                            'Referral Code',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: Colors.black87,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '', // Replace with actual referral code
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.copy, size: 20),
                            onPressed: () {
                              // TODO: Implement copy to clipboard
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Logout Button
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.shade200,
                      blurRadius: 10,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: _buildActionItem(
                  'Logout',
                  'assets/icons/logouticon.svg',
                  () {
                    // Handle logout action
                    final apiService = ApiService();
                    final authProvider =
                        Provider.of<AuthProvider>(context, listen: false);
                    apiService.clearAuthToken();
                    Navigator.of(context).pushReplacementNamed('/login');
                  },
                  textColor: Colors.red,
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  // Keep your existing helper methods like _buildActionItem, _buildToggleItem, etc.
  // Just update the _showEditProfileModal method to use the user profile data

  Widget _buildActionItem(String title, String iconPath, VoidCallback onTap,
      {Color? textColor}) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            SvgPicture.asset(
              iconPath,
              width: 24,
              height: 24,
              color: textColor,
            ),
            const SizedBox(width: 16),
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: textColor ?? Colors.black87,
              ),
            ),
            const Spacer(),
            Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: Colors.grey.shade400,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToggleItem(
      String title, String iconPath, bool value, Function(bool) onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          SvgPicture.asset(
            iconPath,
            width: 24,
            height: 24,
          ),
          const SizedBox(width: 16),
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.black87,
            ),
          ),
          const Spacer(),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: Colors.green,
            activeTrackColor: Colors.green.withOpacity(0.5),
          ),
        ],
      ),
    );
  }

  // Handle KYC verification
  void _handleKycVerification() {
    // Navigate to KYC verification screen
    Navigator.pushNamed(context, AppRoutes.kycVerification);
  }

  // Handle change PIN
  void _handleChangePin() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ForgotPinScreen(),
      ),
    );
  }

  // Show edit profile modal
  void _showEditProfileModal(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    // Use the actual user data for the controllers
    final TextEditingController firstNameController =
        TextEditingController(text: userProvider.userProfile?.firstName ?? '');
    final TextEditingController lastNameController =
        TextEditingController(text: userProvider.userProfile?.lastName ?? '');

    // Loading state for the modal
    bool isUpdating = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 16,
            right: 16,
            top: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(
                child: Text(
                  'Edit Profile',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'First Name',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: firstNameController,
                enabled: !isUpdating,
                decoration: InputDecoration(
                  hintText: 'Enter your first name',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.blue),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Last Name',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: lastNameController,
                enabled: !isUpdating,
                decoration: InputDecoration(
                  hintText: 'Enter your last name',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.blue),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isUpdating
                      ? null
                      : () async {
                          // Get the updated values
                          final firstName = firstNameController.text.trim();
                          final lastName = lastNameController.text.trim();

                          if (firstName.isEmpty || lastName.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Please fill in all fields')),
                            );
                            return;
                          }

                          // Set loading state
                          setModalState(() {
                            isUpdating = true;
                          });

                          try {
                            // Update the profile via API
                            final fullname = '$firstName $lastName';
                            final apiService = ApiService();
                            final authProvider = Provider.of<AuthProvider>(
                                context,
                                listen: false);
                            apiService.setAuthToken(authProvider.token!);
                            await apiService.updateUserProfile(
                                fullname: fullname);

                            // Reload the user profile to get the updated data
                            await userProvider.refreshUserProfile(
                                authToken: authProvider.token);

                            // Show success message
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content:
                                      Text('Profile updated successfully!'),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            }

                            // Close the modal
                            if (context.mounted) {
                              Navigator.pop(context);
                            }
                          } catch (e) {
                            // Show error message
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                      'Failed to update profile: ${e.toString()}'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          } finally {
                            // Reset loading state
                            if (context.mounted) {
                              setModalState(() {
                                isUpdating = false;
                              });
                            }
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: isUpdating
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Text(
                          'Save Changes',
                          style: TextStyle(fontSize: 16),
                        ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
