import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../../../core/routes/app_routes.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

class VerificationScreen extends StatefulWidget {
  final String contactInfo;
  final bool isEmail;
  final String? emailInfo; // Email for switching
  const VerificationScreen({
    Key? key,
    required this.contactInfo,
    this.isEmail = false,
    this.emailInfo,
  }) : super(key: key);

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  final List<TextEditingController> _controllers =
      List.generate(4, (_) => TextEditingController());
  final FocusNode _focusNode = FocusNode();
  bool _isLoading = false;
  bool _usingEmail = false; // Track if user wants to use email

  @override
  void initState() {
    super.initState();
    // Request OTP when screen loads
    _requestOtp();
  }

  @override
  void dispose() {
    for (var c in _controllers) {
      c.dispose();
    }
    _focusNode.dispose();
    super.dispose();
  }

  // Request OTP method
  void _requestOtp() {
    // Determine which contact info to use based on user choice
    final contactInfo = _usingEmail ? widget.emailInfo! : widget.contactInfo;
    final isEmail = _usingEmail;

    if (isEmail) {
      Provider.of<AuthProvider>(context, listen: false)
          .requestEmailVerification(contactInfo)
          .then((_) {
        if (kDebugMode) {
          print('Email OTP request sent successfully');
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('OTP sent to your email')),
          );
        }
      }).catchError((error) {
        if (kDebugMode) {
          print('Failed to request Email OTP: $error');
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to send OTP: ${error.toString()}')),
          );
        }
      });
    } else {
      Provider.of<AuthProvider>(context, listen: false)
          .requestSmsOtp(contactInfo)
          .then((_) {
        if (kDebugMode) {
          print('SMS OTP request sent successfully');
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('OTP sent to your phone')),
          );
        }
      }).catchError((error) {
        if (kDebugMode) {
          print('Failed to request SMS OTP: $error');
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to send OTP: ${error.toString()}')),
          );
        }
      });
    }
  }

  // Modified OTP collection method
  String _getOtpCode() {
    // Don't filter out empty strings, just join all values
    final code =
        _controllers.map((controller) => controller.text.trim()).join();

    if (kDebugMode) {
      print(
          'Individual controller values: ${_controllers.map((c) => '"${c.text}"').toList()}');
      print('Complete OTP: "$code"');
      print('OTP length: ${code.length}');
    }

    return code;
  }

  // Check if all OTP fields are filled
  bool _isOtpComplete() {
    return _controllers
        .every((controller) => controller.text.trim().isNotEmpty);
  }

  // Updated _onConfirm method to use the unified verifyOtp method
  void _onConfirm() async {
    // Get the OTP code
    final code = _getOtpCode();

    if (kDebugMode) {
      print('Attempting to verify with OTP: "$code"');
      print('OTP complete: ${_isOtpComplete()}');
    }

    // Validate OTP code
    if (code.length != 4 || !_isOtpComplete()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please enter a complete 4-digit OTP code')),
      );
      return;
    }

    // Validate that all characters are digits
    if (!RegExp(r'^\d{4}$').hasMatch(code)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('OTP must contain only numbers')),
      );
      return;
    }

    // Set loading state
    setState(() {
      _isLoading = true;
    });

    // Determine which contact info to use based on user choice
    final contactInfo = _usingEmail ? widget.emailInfo! : widget.contactInfo;
    final isEmail = _usingEmail;

    // Verification using the contact info based on user choice
    if (kDebugMode) {
      print(
          'About to verify OTP: "$code" for ${isEmail ? 'email' : 'phone'}: "$contactInfo"');
      print('OTP length: ${code.length}');
    }

    Provider.of<AuthProvider>(context, listen: false)
        .verifyOtp(contactInfo, code, method: isEmail ? 'email' : 'phone')
        .then((_) {
      if (kDebugMode) {
        print('Verification successful, navigating to main screen');
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        Navigator.pushReplacementNamed(context, AppRoutes.main);
      }
    }).catchError((error) {
      if (kDebugMode) {
        print('Verification failed with error: $error');
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Verification failed: ${error.toString()}')),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 24),
              // Logo and change number
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new, size: 20),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  Row(
                    children: [
                      Text('Lucky',
                          style: TextStyle(
                              color: Colors.blue[700],
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Poppins')),
                      Text('Bag',
                          style: TextStyle(
                              color: Colors.blue[700],
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Poppins')),
                    ],
                  ),
                  const SizedBox(width: 20),
                ],
              ),
              const SizedBox(height: 32),
              const Text('Enter authentication code',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(
                  'Enter the 4-digit code that we have sent via ${_usingEmail ? 'email' : 'phone number'}',
                  style: const TextStyle(fontSize: 14, color: Colors.black87)),
              Text(_usingEmail ? widget.emailInfo! : widget.contactInfo,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 32),
              // 4-digit input
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(4, (i) {
                  return Container(
                    width: 60,
                    height: 60,
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.grey.shade300, width: 2),
                    ),
                    child: Center(
                      child: TextField(
                        controller: _controllers[i],
                        focusNode: i == 0 ? _focusNode : null,
                        textAlign: TextAlign.center,
                        keyboardType: TextInputType.number,
                        maxLength: 1,
                        style: const TextStyle(
                            fontSize: 24, fontWeight: FontWeight.bold),
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          counterText: '',
                        ),
                        onChanged: (val) {
                          // Ensure only digits are entered
                          if (val.isNotEmpty &&
                              !RegExp(r'[0-9]').hasMatch(val)) {
                            _controllers[i].text = '';
                            return;
                          }

                          if (val.isNotEmpty && i < 3) {
                            FocusScope.of(context).nextFocus();
                          } else if (val.isNotEmpty && i == 3) {
                            // Auto-submit when the last digit is entered
                            FocusScope.of(context).unfocus();
                            Future.delayed(const Duration(milliseconds: 200),
                                () {
                              if (_isOtpComplete()) {
                                _onConfirm();
                              }
                            });
                          } else if (val.isEmpty && i > 0) {
                            // Move focus back when deleting
                            FocusScope.of(context).previousFocus();
                          }
                        },
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 16),
              // Use Email button (only show if email is available)
              if (widget.emailInfo != null && widget.emailInfo!.isNotEmpty) ...[
                TextButton(
                  onPressed: () {
                    setState(() {
                      _usingEmail = !_usingEmail;
                    });
                    // Clear OTP fields when switching
                    for (var controller in _controllers) {
                      controller.clear();
                    }
                    // Request new OTP for the selected method
                    _requestOtp();
                  },
                  child: Text(
                    _usingEmail ? 'Use Phone Number' : 'Use Email',
                    style: TextStyle(
                      color: Colors.blue[700],
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              // Confirm button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.lightBlue[200],
                    foregroundColor: Colors.black87,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: _isLoading ? null : _onConfirm,
                  child: _isLoading
                      ? const CircularProgressIndicator()
                      : const Text('Confirm', style: TextStyle(fontSize: 16)),
                ),
              ),
              const SizedBox(height: 16),
              // Resend OTP button
              ElevatedButton(
                onPressed: _isLoading
                    ? null
                    : () {
                        setState(() {
                          _isLoading = true;
                        });

                        // Call the API to request a new OTP
                        _requestOtp();

                        // Reset loading state after a delay
                        Future.delayed(const Duration(seconds: 2), () {
                          if (mounted) {
                            setState(() {
                              _isLoading = false;
                            });
                          }
                        });
                      },
                child: const Text('Resend OTP'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
