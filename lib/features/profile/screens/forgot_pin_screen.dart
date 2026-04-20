import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'otp_verification_screen.dart';

class ForgotPinScreen extends StatefulWidget {
  const ForgotPinScreen({Key? key}) : super(key: key);

  @override
  State<ForgotPinScreen> createState() => _ForgotPinScreenState();
}

class _ForgotPinScreenState extends State<ForgotPinScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  bool _isUsingEmail = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Forgot Pin',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              Text(
                _isUsingEmail
                    ? 'Enter your email address to reset your pin'
                    : 'Enter your phone number to reset your pin',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 32),

              // Input Field
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: TextField(
                  controller:
                      _isUsingEmail ? _emailController : _phoneController,
                  keyboardType: _isUsingEmail
                      ? TextInputType.emailAddress
                      : TextInputType.phone,
                  onChanged: (value) =>
                      setState(() {}), // Trigger rebuild when text changes
                  decoration: InputDecoration(
                    prefixIcon: Icon(
                      _isUsingEmail
                          ? Icons.email_outlined
                          : Icons.phone_outlined,
                      color: Colors.grey[600],
                    ),
                    hintText: _isUsingEmail
                        ? 'Enter your email address'
                        : 'Enter your phone number',
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                    prefixText: _isUsingEmail ? null : '+234 ',
                    prefixStyle: TextStyle(
                      color: Colors.blue,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Switch between phone/email
              Center(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _isUsingEmail = !_isUsingEmail;
                    });
                  },
                  child: Text(
                    _isUsingEmail ? 'Use Phone Number' : 'Use Email Address',
                    style: const TextStyle(
                      color: Colors.blue,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),

              const Spacer(),

              // Continue Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed:
                      _canContinue() && !_isLoading ? _handleContinue : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _canContinue() && !_isLoading
                        ? Colors.blue
                        : Colors.grey,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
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
                          'Continue',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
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

  bool _canContinue() {
    if (_isUsingEmail) {
      return _emailController.text.trim().isNotEmpty &&
          _emailController.text.contains('@');
    } else {
      return _phoneController.text.trim().isNotEmpty &&
          _phoneController.text.length >= 10;
    }
  }

  void _handleContinue() async {
    if (!_canContinue()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      // Simulate API call to send OTP
      await Future.delayed(const Duration(seconds: 2));

      // Navigate to OTP verification screen
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => OtpVerificationScreen(
              contactInfo: _isUsingEmail
                  ? _emailController.text.trim()
                  : '+234 ${_phoneController.text.trim()}',
              isEmail: _isUsingEmail,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}
