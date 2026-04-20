import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../core/constants/font_constants.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Notifications',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 24,
            fontFamily: FontConstants.fontFamily,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              _buildNotificationItem(
                context,
                title: 'Deposit',
                message: '₦20,000 Has been added to your account',
                time: '34m ago',
                iconPath: 'assets/icons/depositicon.svg',
                iconColor: Colors.blue,
                iconBackgroundColor: Colors.blue.shade50,
              ),
              const SizedBox(height: 16),
              _buildNotificationItem(
                context,
                title: 'Withdrawal',
                message: '₦20,000 Has been removed From your account',
                time: '34m ago',
                iconPath: 'assets/icons/withdrawalicon.svg',
                iconColor: Colors.blue,
                iconBackgroundColor: Colors.blue.shade50,
              ),
              const SizedBox(height: 16),
              _buildNotificationItem(
                context,
                title: 'Failed Withdrawal',
                message: 'Your withdrawal could not be processed',
                time: '34m ago',
                iconPath: 'assets/icons/failedgameicon.svg',
                iconColor: Colors.white,
                iconBackgroundColor: Colors.red,
                showErrorIcon: true,
              ),
              const SizedBox(height: 16),
              _buildNotificationItem(
                context,
                title: 'Failed Game',
                message: 'Your were not able to enter the selected game',
                time: '34m ago',
                iconPath: 'assets/icons/failedgameicon.svg',
                iconColor: Colors.white,
                iconBackgroundColor: Colors.red,
                showErrorIcon: true,
              ),
              const SizedBox(height: 16),
              _buildNotificationItem(
                context,
                title: '+234*********53',
                message: 'Has just won ₦20,000',
                time: '34m ago',
                iconPath: 'assets/icons/winnersicon.svg',
                iconColor: Colors.white,
                iconBackgroundColor: Colors.amber,
              ),
              const SizedBox(height: 16),
              _buildNotificationItem(
                context,
                title: '+234*********53',
                message: 'Has just won ₦20,000',
                time: '34m ago',
                iconPath: 'assets/icons/winnersicon.svg',
                iconColor: Colors.white,
                iconBackgroundColor: Colors.amber,
              ),
            ],
          ),
        ),
      ),
      bottomSheet: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: ElevatedButton(
          onPressed: () {
            // Clear all notifications logic
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('All notifications cleared')),
            );
            Navigator.pop(context);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF2D3142),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          child: const Text(
            'Clear All',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              fontFamily: FontConstants.fontFamily,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationItem(
    BuildContext context, {
    required String title,
    required String message,
    required String time,
    required String iconPath,
    required Color iconColor,
    required Color iconBackgroundColor,
    bool showErrorIcon = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: iconBackgroundColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: SvgPicture.asset(
                      iconPath,
                      width: 30,
                      height: 30,
                      color: iconColor,
                    ),
                  ),
                ),
                if (showErrorIcon)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.close,
                          color: Colors.red,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      fontFamily: FontConstants.fontFamily,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    message,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                      fontFamily: FontConstants.fontFamily,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              time,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade500,
                fontFamily: FontConstants.fontFamily,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
