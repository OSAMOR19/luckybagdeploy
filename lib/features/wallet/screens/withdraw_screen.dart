import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/cache_service.dart';
import '../providers/wallet_provider.dart';
import '../../transactions/providers/transactions_provider.dart';
import '../../auth/providers/auth_provider.dart';

class WithdrawScreen extends StatefulWidget {
  const WithdrawScreen({Key? key}) : super(key: key);

  @override
  State<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends State<WithdrawScreen> {
  final TextEditingController _accountNumberController =
      TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _bankSearchController = TextEditingController();
  final ApiService _apiService = ApiService();
  final CacheService _cacheService = CacheService();

  List<Map<String, dynamic>> _banks = [];
  List<Map<String, dynamic>> _filteredBanks = [];
  Map<String, dynamic>? _selectedBank;
  List<Map<String, dynamic>> _savedAccounts = [];
  Map<String, dynamic>? _selectedAccount;
  bool _isLoadingBanks = false;
  bool _isWithdrawing = false;
  bool _hasSelectedAccount = false;
  bool _isValidatingAccount = false;
  String? _validatedAccountName;
  String? _validationError;
  final TextEditingController _pinController = TextEditingController();
  final FocusNode _pinFocusNode = FocusNode();
  bool? _hasPin; // null = unknown, true = has PIN, false = no PIN
  bool _isCheckingPin = false;

  // OTP related variables
  final List<TextEditingController> _otpControllers =
      List.generate(4, (index) => TextEditingController());
  final List<FocusNode> _otpFocusNodes =
      List.generate(4, (index) => FocusNode());

  @override
  void initState() {
    super.initState();
    _loadBanks();
    _loadSavedAccounts();
    _checkPinStatus();

    // Add listener to PIN controller for real-time updates
    _pinController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _pinController.dispose();
    _pinFocusNode.dispose();
    for (var controller in _otpControllers) {
      controller.dispose();
    }
    for (var focusNode in _otpFocusNodes) {
      focusNode.dispose();
    }
    super.dispose();
  }

  Future<void> _checkPinStatus() async {
    setState(() {
      _isCheckingPin = true;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.isAuthenticated && authProvider.token != null) {
        _apiService.setAuthToken(authProvider.token!);
        _hasPin = await _apiService.hasPin();
      } else {
        // If not authenticated, we can't check PIN status
        _hasPin = null;
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error checking PIN status: $e');
      }

      // Handle different error types more intelligently
      String errorMessage = e.toString().toLowerCase();

      if (errorMessage.contains('404') || errorMessage.contains('not found')) {
        // API explicitly says no PIN exists
        _hasPin = false;
      } else if (errorMessage.contains('401') ||
          errorMessage.contains('unauthorized')) {
        // Authentication issue - keep as unknown
        _hasPin = null;
      } else if (errorMessage.contains('network') ||
          errorMessage.contains('timeout')) {
        // Network issue - keep as unknown
        _hasPin = null;
      } else {
        // For any other error, assume user has PIN (safer approach)
        // This prevents the app from asking for PIN creation when user already has one
        _hasPin = true;
      }
    } finally {
      if (mounted) {
        setState(() {
          _isCheckingPin = false;
        });
      }
    }
  }

  Future<void> _validateAccountIfReady(String value) async {
    if (value.length == 10 && _selectedBank != null) {
      setState(() {
        _isValidatingAccount = true;
        _validatedAccountName = null;
        _validationError = null;
      });
      try {
        final resp = await _apiService.validateBankAccount(
          bankCode: _selectedBank!['code'] ?? '',
          accountNumber: value,
          bankName: _selectedBank!['name'] ?? '',
        );
        final name = resp['data']?['validation']?['accountName'] ??
            resp['validation']?['accountName'];
        setState(() {
          _validatedAccountName = name?.toString();
          _validationError = null;
        });
      } catch (e) {
        setState(() {
          _validatedAccountName = null;
          _validationError = e.toString();
        });

        // Show error message to user with helpful guidance
        if (mounted) {
          String errorMessage = e.toString();
          if (errorMessage
              .contains('Account name does not match your registered name')) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Account name mismatch',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Please update your profile name to match your bank account name',
                    ),
                  ],
                ),
                backgroundColor: Colors.orange.shade700,
                duration: const Duration(seconds: 5),
                action: SnackBarAction(
                  label: 'Update Profile',
                  textColor: Colors.white,
                  onPressed: () {
                    // Navigate to profile screen
                    Navigator.pushNamed(context, '/profile');
                  },
                ),
              ),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Account validation failed: $errorMessage'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      } finally {
        if (mounted) {
          setState(() {
            _isValidatingAccount = false;
          });
        }
      }
    } else {
      setState(() {
        _validatedAccountName = null;
        _validationError = null;
      });
    }
  }

  Future<String?> _promptForPin() async {
    _pinController.clear();
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Enter PIN to Confirm Withdrawal',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Enter your 4-digit PIN to confirm this withdrawal.',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 24),
                // Hidden PIN input field
                Opacity(
                  opacity: 0,
                  child: TextField(
                    controller: _pinController,
                    focusNode: _pinFocusNode,
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    autofocus: true,
                    onChanged: (value) {
                      setState(() {
                        // This will trigger a rebuild to update the visual PIN boxes
                      });
                    },
                    decoration: const InputDecoration(
                      counterText: '',
                    ),
                  ),
                ),
                // PIN Input Fields
                GestureDetector(
                  onTap: () {
                    // Focus the hidden text field when tapped anywhere in this area
                    if (_pinFocusNode.canRequestFocus) {
                      _pinFocusNode.requestFocus();
                    }
                  },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(4, (index) {
                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: Colors.grey.shade300,
                            width: 1,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Text(
                            index < _pinController.text.length ? '•' : '',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _pinController.text.length == 4
                        ? () {
                            final pin = _pinController.text.trim();
                            if (pin.length == 4 &&
                                RegExp(r'^\d{4}$').hasMatch(pin)) {
                              Navigator.pop(context, pin);
                            }
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _pinController.text.length == 4
                          ? Colors.blue
                          : Colors.grey.shade300,
                      foregroundColor: _pinController.text.length == 4
                          ? Colors.white
                          : Colors.grey.shade600,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Confirm Withdrawal',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: GestureDetector(
                    onTap: () {
                      // TODO: Implement forgot PIN functionality
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Contact support to reset your PIN')),
                      );
                    },
                    child: Text(
                      'Forgot PIN?',
                      style: TextStyle(
                        color: Colors.blue.shade600,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<String?> _promptForCreatePin() async {
    _pinController.clear();
    // Use the existing _pinFocusNode instead of creating a new one

    // Ensure the focus node is requested
    Future.delayed(Duration.zero, () {
      if (_pinFocusNode.canRequestFocus) {
        _pinFocusNode.requestFocus();
      }
    });

    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (BuildContext context, StateSetter setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Text(
                  'Create Pin',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Set up a 4-digit PIN to authorize withdrawals.',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),

                // Hidden PIN input field - Make sure it's accessible
                Opacity(
                  opacity: 0,
                  child: TextField(
                    controller: _pinController,
                    focusNode: _pinFocusNode,
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    autofocus: true,
                    onChanged: (value) {
                      setModalState(() {
                        // This will trigger a rebuild to update the visual PIN boxes
                      });
                    },
                    decoration: const InputDecoration(
                      counterText: '',
                    ),
                  ),
                ),
                // PIN Input Fields
                GestureDetector(
                  onTap: () {
                    // Focus the hidden text field when tapped anywhere in this area
                    if (_pinFocusNode.canRequestFocus) {
                      _pinFocusNode.requestFocus();
                    }
                  },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(4, (index) {
                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: Colors.grey.shade300,
                            width: 1,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Text(
                            index < _pinController.text.length ? '•' : '',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _pinController.text.length == 4
                        ? () {
                            final pin = _pinController.text.trim();
                            if (pin.length == 4 &&
                                RegExp(r'^\d{4}$').hasMatch(pin)) {
                              Navigator.pop(context, pin);
                            }
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _pinController.text.length == 4
                          ? Colors.blue
                          : Colors.grey.shade300,
                      foregroundColor: _pinController.text.length == 4
                          ? Colors.white
                          : Colors.grey.shade600,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      _pinController.text.length == 4
                          ? 'Create Pin'
                          : 'Create Pin',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<String?> _promptForConfirmPin() async {
    _pinController.clear();
    // Use the existing _pinFocusNode instead of creating a new one

    // Ensure the focus node is requested
    Future.delayed(Duration.zero, () {
      if (_pinFocusNode.canRequestFocus) {
        _pinFocusNode.requestFocus();
      }
    });

    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Text(
                  'Confirm Pin',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Re-enter 4-digit PIN to authorize withdrawals.',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),

                // Hidden PIN input field - Make sure it's accessible
                Opacity(
                  opacity: 0,
                  child: TextField(
                    controller: _pinController,
                    focusNode: _pinFocusNode,
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    autofocus: true,
                    onChanged: (value) {
                      setModalState(() {
                        // This will trigger a rebuild to update the visual PIN boxes
                      });
                    },
                    decoration: const InputDecoration(
                      counterText: '',
                    ),
                  ),
                ),
                // PIN Input Fields
                GestureDetector(
                  onTap: () {
                    // Focus the hidden text field when tapped anywhere in this area
                    if (_pinFocusNode.canRequestFocus) {
                      _pinFocusNode.requestFocus();
                    }
                  },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(4, (index) {
                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: Colors.grey.shade300,
                            width: 1,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Text(
                            index < _pinController.text.length ? '•' : '',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _pinController.text.length == 4
                        ? () {
                            final pin = _pinController.text.trim();
                            print(
                                'PIN Debug - Raw text: "${_pinController.text}"');
                            print('PIN Debug - Trimmed: "$pin"');
                            print('PIN Debug - Length: ${pin.length}');
                            print(
                                'PIN Debug - Is numeric: ${RegExp(r'^\d{4}$').hasMatch(pin)}');

                            if (pin.length == 4 &&
                                RegExp(r'^\d{4}$').hasMatch(pin)) {
                              print('PIN Debug - Valid PIN, returning: $pin');
                              Navigator.pop(context, pin);
                            } else {
                              print('PIN Debug - Invalid PIN');
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                      'Please enter exactly 4 digits. Current: ${pin.length} digits'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _pinController.text.length == 4
                          ? Colors.blue
                          : Colors.grey.shade300,
                      foregroundColor: _pinController.text.length == 4
                          ? Colors.white
                          : Colors.grey.shade600,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      _pinController.text.length == 4
                          ? 'Confirm Pin'
                          : 'Confirm Pin',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // OTP Verification Methods

  String _getOtpCode() {
    return _otpControllers.map((controller) => controller.text.trim()).join();
  }

  bool _isOtpComplete() {
    return _otpControllers
        .every((controller) => controller.text.trim().isNotEmpty);
  }

  Future<bool?> _promptForOtp() async {
    // Clear previous OTP
    for (var controller in _otpControllers) {
      controller.clear();
    }

    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Text(
                  'Verify OTP',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Enter the 4-digit OTP sent to your phone number',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),

                // OTP Input Fields
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: List.generate(4, (index) {
                    return SizedBox(
                      width: 50,
                      height: 50,
                      child: TextField(
                        controller: _otpControllers[index],
                        focusNode: _otpFocusNodes[index],
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        maxLength: 1,
                        onChanged: (value) {
                          setModalState(() {});
                          if (value.isNotEmpty && index < 3) {
                            _otpFocusNodes[index + 1].requestFocus();
                          } else if (value.isEmpty && index > 0) {
                            _otpFocusNodes[index - 1].requestFocus();
                          }
                        },
                        decoration: InputDecoration(
                          counterText: '',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: Colors.grey.shade300),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(color: Colors.blue),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 24),

                // Verify button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isOtpComplete()
                        ? () {
                            Navigator.pop(context, true);
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          _isOtpComplete() ? Colors.blue : Colors.grey.shade300,
                      foregroundColor: _isOtpComplete()
                          ? Colors.white
                          : Colors.grey.shade600,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Verify OTP',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _loadBanks() async {
    print('_loadBanks: Starting to load banks'); // Debug print
    if (_isLoadingBanks) return;

    setState(() {
      _isLoadingBanks = true;
    });

    try {
      // Check cache first
      final cachedBanks = _cacheService.getData(CacheKeys.banks);
      if (cachedBanks != null) {
        print('_loadBanks: Using cached banks data');
        _banks = List<Map<String, dynamic>>.from(cachedBanks);
        _filteredBanks = List<Map<String, dynamic>>.from(_banks);
        setState(() {
          _isLoadingBanks = false;
        });
        return;
      }

      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      print('_loadBanks: Auth token: ${authProvider.token}'); // Debug print
      _apiService.setAuthToken(authProvider.token ?? '');

      print('_loadBanks: Calling API getBanks()'); // Debug print
      final response = await _apiService.getBanks();
      print('_loadBanks: API response type: ${response.runtimeType}');
      print('_loadBanks: API response keys: ${response.keys.toList()}');
      if (response['data'] != null) {
        print('_loadBanks: Data type: ${response['data'].runtimeType}');
        if (response['data'] is Map) {
          final dataMap = response['data'] as Map;
          print('_loadBanks: Data keys: ${dataMap.keys.toList()}');
          if (dataMap['banks'] != null) {
            print('_loadBanks: Banks type: ${dataMap['banks'].runtimeType}');
            if (dataMap['banks'] is Map) {
              print(
                  '_loadBanks: Banks keys: ${(dataMap['banks'] as Map).keys.toList()}');
            }
          }
        }
      }

      setState(() {
        // Debug: Print the response structure
        print('_loadBanks: Response keys: ${response.keys.toList()}');
        if (response['data'] != null) {
          print(
              '_loadBanks: Data keys: ${(response['data'] as Map).keys.toList()}');
        }

        // Support multiple possible response shapes
        List<dynamic>? banksDynamic;
        final data = response['data'];
        if (data is Map && data['bank_list'] is List) {
          banksDynamic = data['bank_list'];
          print('_loadBanks: Found banks in data.bank_list');
        } else if (data is Map &&
            data['banks'] is Map &&
            data['banks']['bank_list'] is List) {
          banksDynamic = data['banks']['bank_list'];
          print('_loadBanks: Found banks in data.banks.bank_list');
        } else if (data is Map && data['banks'] is List) {
          banksDynamic = data['banks'];
          print('_loadBanks: Found banks in data.banks');
        } else if (response['banks'] is List) {
          banksDynamic = response['banks'];
          print('_loadBanks: Found banks in response.banks');
        } else if (response['data'] is List) {
          banksDynamic = response['data'] as List<dynamic>;
          print('_loadBanks: Found banks in response.data (direct list)');
        } else if (response['banks'] is List) {
          banksDynamic = response['banks'] as List<dynamic>;
          print('_loadBanks: Found banks in response.banks');
        } else if (response['bank_list'] is List) {
          banksDynamic = response['bank_list'] as List<dynamic>;
          print('_loadBanks: Found banks in response.bank_list');
        } else {
          print('_loadBanks: No banks found in expected locations');
          // Try to find any list in the response that might contain banks
          for (var key in response.keys) {
            print(
                '_loadBanks: Checking key: $key, type: ${response[key].runtimeType}');
            if (response[key] is List) {
              final list = response[key] as List;
              print('_loadBanks: Found list in $key with ${list.length} items');
              if (list.isNotEmpty && list.first is Map) {
                final firstItem = list.first as Map;
                print(
                    '_loadBanks: First item keys: ${firstItem.keys.toList()}');
                if (firstItem.containsKey('name') ||
                    firstItem.containsKey('code')) {
                  banksDynamic = list;
                  print('_loadBanks: Found banks in response.$key');
                  break;
                }
              }
            }
          }
        }

        if (banksDynamic != null) {
          print('_loadBanks: Processing ${banksDynamic.length} banks');
          print('_loadBanks: First bank data: ${banksDynamic.first}');
          _banks = banksDynamic
              .map((e) => Map<String, dynamic>.from(e as Map))
              .map((e) => {
                    'id': e['id'] ?? e['bank_id'] ?? e['code'] ?? e['name'],
                    'name': e['name'] ?? e['bank_name'] ?? e['label'] ?? 'Bank',
                    'code': e['code'] ?? e['bank_code'] ?? e['sort_code'] ?? '',
                    'logo': e['logo'] ?? '',
                  })
              .toList();
          print('_loadBanks: Processed banks: ${_banks.length}');
          print('_loadBanks: First processed bank: ${_banks.first}');
          _filteredBanks = List.from(_banks);
          print('_loadBanks: Filtered banks: ${_filteredBanks.length}');
        } else {
          print(
              '_loadBanks: No banks found in expected locations, trying fallback parsing');

          // Last resort: try to parse the response as a direct list of banks
          // Look for any key that contains a list of objects with 'name' and 'code'
          for (var key in response.keys) {
            if (response[key] is List) {
              final list = response[key] as List;
              if (list.isNotEmpty) {
                final firstItem = list.first;
                if (firstItem is Map &&
                    (firstItem.containsKey('name') ||
                        firstItem.containsKey('code'))) {
                  banksDynamic = list;
                  print('_loadBanks: Found banks in fallback key: $key');
                  break;
                }
              }
            }
          }

          if (banksDynamic != null) {
            print(
                '_loadBanks: Processing ${banksDynamic.length} banks from fallback');
            _banks = banksDynamic
                .map((e) => Map<String, dynamic>.from(e as Map))
                .map((e) => {
                      'id': e['id'] ?? e['bank_id'] ?? e['code'] ?? e['name'],
                      'name':
                          e['name'] ?? e['bank_name'] ?? e['label'] ?? 'Bank',
                      'code':
                          e['code'] ?? e['bank_code'] ?? e['sort_code'] ?? '',
                      'logo': e['logo'] ?? '',
                    })
                .toList();
            _filteredBanks = List.from(_banks);
          } else {
            print('_loadBanks: No banks found, using empty list');
            _banks = [];
            _filteredBanks = [];
          }
        }
        print('_loadBanks: Banks loaded: ${_banks.length} banks');

        // Cache the banks for 20 minutes
        if (_banks.isNotEmpty) {
          _cacheService.setData(CacheKeys.banks, _banks);
          print('_loadBanks: Banks cached for 20 minutes');
        }

        // Ensure filtered banks are populated if banks are loaded
        if (_banks.isNotEmpty && _filteredBanks.isEmpty) {
          _filteredBanks = List.from(_banks);
          print(
              '_loadBanks: Repopulated filtered banks: ${_filteredBanks.length}');
        }
      });
    } catch (e) {
      print('_loadBanks: Error loading banks: $e'); // Debug print

      // Fallback to mock data if API fails
      print('_loadBanks: Using fallback mock data'); // Debug print
      setState(() {
        _banks = [
          {'id': '1', 'name': 'Access Bank', 'code': '044'},
          {'id': '2', 'name': 'GTBank', 'code': '058'},
          {'id': '3', 'name': 'First Bank', 'code': '011'},
          {'id': '4', 'name': 'Zenith Bank', 'code': '057'},
          {'id': '5', 'name': 'UBA', 'code': '033'},
          {'id': '6', 'name': 'Opay', 'code': '999992'},
          {'id': '7', 'name': 'Kuda Bank', 'code': '090267'},
          {'id': '8', 'name': 'Palmpay', 'code': '999991'},
        ];
        _filteredBanks = List.from(_banks);
        print(
            '_loadBanks: Fallback banks loaded: ${_banks.length} banks'); // Debug print
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Using offline bank list. API error: $e')),
        );
      }
    } finally {
      setState(() {
        _isLoadingBanks = false;
      });
      print(
          '_loadBanks: Loading finished, _isLoadingBanks = false'); // Debug print
    }
  }

  // Delete saved account
  Future<void> _deleteSavedAccount(int accountId) async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.token == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Authentication required. Please login again.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      _apiService.setAuthToken(authProvider.token!);

      // Show confirmation dialog
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Delete Saved Account'),
          content: const Text(
              'Are you sure you want to delete this saved account? This action cannot be undone.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Delete'),
            ),
          ],
        ),
      );

      if (confirmed != true) return;

      // Show loading
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Deleting account...'),
            duration: Duration(seconds: 2),
          ),
        );
      }

      final success = await _apiService.deleteSavedAccount(accountId);

      if (success) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Account deleted successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }

        // Clear cache and reload saved accounts
        _cacheService.clearCache(CacheKeys.savedAccounts);
        await _loadSavedAccounts();
      }
    } catch (e) {
      print('_deleteSavedAccount: Error deleting account: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete account: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _loadSavedAccounts() async {
    try {
      // Check cache first
      final cachedAccounts = _cacheService.getData(CacheKeys.savedAccounts);
      if (cachedAccounts != null) {
        print('_loadSavedAccounts: Using cached saved accounts data');
        _savedAccounts = List<Map<String, dynamic>>.from(cachedAccounts);
        setState(() {});
        return;
      }

      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;

      if (token == null || token.isEmpty) {
        print('_loadSavedAccounts: No auth token available');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Authentication required. Please login again.'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      print('_loadSavedAccounts: Setting auth token and fetching accounts');
      _apiService.setAuthToken(token);
      final accounts = await _apiService.getSavedAccounts();

      print(
          '_loadSavedAccounts: Received ${accounts.length} accounts from API');
      final processedAccounts = accounts
          .map((a) => {
                'id': a['id'],
                'bank_name': a['bank_name'] ?? 'Bank',
                'account_number': a['account_number'] ??
                    (a['account_number_last4'] != null
                        ? '******${a['account_number_last4']}'
                        : '******'),
                'account_name': a['account_name'] ?? '',
              })
          .toList();

      setState(() {
        _savedAccounts = processedAccounts;
      });

      // Cache the saved accounts for 20 minutes
      if (processedAccounts.isNotEmpty) {
        _cacheService.setData(CacheKeys.savedAccounts, processedAccounts);
        print('_loadSavedAccounts: Saved accounts cached for 20 minutes');
      } else {
        print('_loadSavedAccounts: No saved accounts found');
      }
    } catch (e) {
      print('_loadSavedAccounts: Error loading saved accounts: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load saved accounts: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showBankSelection() {
    // Reset search when opening modal
    _bankSearchController.clear();
    _filteredBanks = List.from(_banks);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          height: MediaQuery.of(context).size.height * 0.8,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: Colors.grey.shade200),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Select a Bank',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              // Search Field
              Container(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _bankSearchController,
                  decoration: InputDecoration(
                    hintText: 'Search banks...',
                    prefixIcon: const Icon(Icons.search),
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
                    filled: true,
                    fillColor: Colors.grey.shade50,
                  ),
                  onChanged: (value) {
                    setModalState(() {
                      if (value.isEmpty) {
                        _filteredBanks = List.from(_banks);
                      } else {
                        _filteredBanks = _banks.where((bank) {
                          final bankName =
                              bank['name']?.toString().toLowerCase() ?? '';
                          final bankCode =
                              bank['code']?.toString().toLowerCase() ?? '';
                          final searchQuery = value.toLowerCase();
                          return bankName.contains(searchQuery) ||
                              bankCode.contains(searchQuery);
                        }).toList();
                      }
                    });
                  },
                ),
              ),
              // Results count
              if (!_isLoadingBanks)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '${_filteredBanks.length} bank(s) found',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              Expanded(
                child: _isLoadingBanks
                    ? const Center(child: CircularProgressIndicator())
                    : _banks.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.error_outline,
                                  size: 64,
                                  color: Colors.grey.shade400,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Failed to load banks',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Please try again later',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey.shade500,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : _filteredBanks.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.search_off,
                                      size: 64,
                                      color: Colors.grey.shade400,
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'No banks found',
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Try searching with a different term',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey.shade500,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : ListView.builder(
                                itemCount: _filteredBanks.length,
                                itemBuilder: (context, index) {
                                  final bank = _filteredBanks[index];
                                  return ListTile(
                                    leading: Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: Colors.blue.shade50,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: bank['logo'] != null &&
                                              bank['logo'].toString().isNotEmpty
                                          ? ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              child: CachedNetworkImage(
                                                imageUrl: bank['logo'],
                                                width: 40,
                                                height: 40,
                                                fit: BoxFit.cover,
                                                placeholder: (context, url) =>
                                                    Container(
                                                  width: 40,
                                                  height: 40,
                                                  decoration: BoxDecoration(
                                                    color: Colors.grey.shade200,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8),
                                                  ),
                                                  child: const Icon(
                                                    Icons.account_balance,
                                                    color: Colors.grey,
                                                    size: 20,
                                                  ),
                                                ),
                                                errorWidget:
                                                    (context, url, error) =>
                                                        Container(
                                                  width: 40,
                                                  height: 40,
                                                  decoration: BoxDecoration(
                                                    color: Colors.grey.shade200,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8),
                                                  ),
                                                  child: const Icon(
                                                    Icons.account_balance,
                                                    color: Colors.grey,
                                                    size: 20,
                                                  ),
                                                ),
                                              ),
                                            )
                                          : const Icon(
                                              Icons.account_balance,
                                              color: Colors.blue,
                                            ),
                                    ),
                                    title: Text(
                                      bank['name'] ?? 'Unknown Bank',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    subtitle: Text(
                                      'Code: ${bank['code'] ?? 'N/A'}',
                                      style: TextStyle(
                                        color: Colors.grey.shade600,
                                        fontSize: 12,
                                      ),
                                    ),
                                    onTap: () {
                                      setState(() {
                                        _selectedBank = bank;
                                        _hasSelectedAccount = false;
                                        _validatedAccountName = null;
                                        _validationError = null;
                                      });
                                      Navigator.pop(context);
                                    },
                                  );
                                },
                              ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAccountSelection() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.5,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: Colors.grey.shade200),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Choose Bank Account',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Column(
                children: [
                  ..._savedAccounts.map((account) => ListTile(
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Icon(
                            Icons.check_circle,
                            color: Colors.green,
                          ),
                        ),
                        title: Text(
                          account['bank_name'],
                          style: const TextStyle(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        subtitle: Text(account['account_number']),
                        trailing: IconButton(
                          onPressed: () async {
                            final id = account['id'];
                            final intId =
                                id is String ? int.tryParse(id) : (id as int?);
                            if (intId != null) {
                              await _deleteSavedAccount(intId);
                            } else {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Invalid account ID'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            }
                          },
                          icon: const Icon(Icons.close, size: 20),
                        ),
                        onTap: () {
                          setState(() {
                            _selectedAccount = account;
                            _hasSelectedAccount = true;
                          });
                          Navigator.pop(context);
                        },
                      )),
                  ListTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(
                        Icons.add,
                        color: Colors.blue,
                      ),
                    ),
                    title: const Text(
                      'Add a New Account',
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        color: Colors.blue,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      setState(() {
                        _hasSelectedAccount = false;
                        _selectedAccount = null;
                      });
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSwitchBankAccountModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: Colors.grey.shade200),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Switch Bank Account',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Column(
                children: [
                  // Saved Accounts Section
                  if (_savedAccounts.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      child: const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Saved Accounts',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ),
                    ..._savedAccounts.map((account) => ListTile(
                          leading: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: Colors.green.shade50,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Icon(
                              Icons.check_circle,
                              color: Colors.green,
                            ),
                          ),
                          title: Text(
                            account['bank_name'] ?? 'Bank',
                            style: const TextStyle(
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                account['account_number'] ?? '',
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 12,
                                ),
                              ),
                              if (account['account_name'] != null &&
                                  account['account_name'].toString().isNotEmpty)
                                Text(
                                  account['account_name'],
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 12,
                                  ),
                                ),
                            ],
                          ),
                          trailing: IconButton(
                            onPressed: () async {
                              final id = account['id'];
                              final intId = id is String
                                  ? int.tryParse(id)
                                  : (id as int?);
                              if (intId != null) {
                                await _deleteSavedAccount(intId);
                              } else {
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Invalid account ID'),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                              }
                            },
                            icon: const Icon(Icons.delete_outline,
                                color: Colors.red, size: 20),
                          ),
                          onTap: () {
                            setState(() {
                              _selectedAccount = account;
                              _hasSelectedAccount = true;
                              _selectedBank = null;
                              _accountNumberController.clear();
                              _validatedAccountName = null;
                            });
                            Navigator.pop(context);
                          },
                        )),
                  ],

                  // Divider
                  if (_savedAccounts.isNotEmpty)
                    Divider(color: Colors.grey.shade200),

                  // Add New Account Option
                  ListTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(
                        Icons.add,
                        color: Colors.blue,
                      ),
                    ),
                    title: const Text(
                      'Add a New Bank Account',
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        color: Colors.blue,
                      ),
                    ),
                    subtitle: const Text(
                      'Enter bank details manually',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      setState(() {
                        _hasSelectedAccount = false;
                        _selectedAccount = null;
                        _selectedBank = null;
                        _accountNumberController.clear();
                        _validatedAccountName = null;
                      });
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool> _showConfirmationModal() async {
    // Debug: Print selected bank info
    if (kDebugMode) {
      print('Confirmation Modal - Selected Bank: $_selectedBank');
      print('Confirmation Modal - Selected Account: $_selectedAccount');
      print('Confirmation Modal - Bank Name: ${_selectedBank?['name']}');
      print(
          'Confirmation Modal - Account Bank Name: ${_selectedAccount?['bank_name']}');
    }

    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (context) => Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Container(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Confirm to Withdraw',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Transaction details
                  _buildDetailRow(
                      'Bank Name',
                      _selectedBank?['name'] ??
                          _selectedAccount?['bank_name'] ??
                          'N/A'),
                  const SizedBox(height: 8),
                  _buildDetailRow('Amount (₦)', '₦${_amountController.text}'),
                  const SizedBox(height: 8),
                  _buildDetailRow('Account Number', _getMaskedAccountNumber()),
                  const SizedBox(height: 8),
                  _buildDetailRow('Account Name', _getMaskedAccountName()),
                  const SizedBox(height: 24),
                  // Action buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(context, true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'Confirm',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ) ??
        false;
  }

  Future<bool> _showBvnVerificationModal() async {
    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (context) => Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Container(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Title
                  const Text(
                    'BVN Verification Required',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),

                  // Body text
                  const Text(
                    'To withdraw more than ₦50,000, we need to verify your BVN. This ensures your account is secure and compliant.',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),

                  // Warning note
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.orange.shade200),
                    ),
                    child: const Text(
                      'Note: Your account will be placed on hold if you cancel.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.orange,
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Continue button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context, true);
                        // Navigate to KYC verification screen
                        Navigator.pushNamed(context, '/kyc-verification');
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'Continue',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Cancel button
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.blue,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ) ??
        false;
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.grey.shade600,
            fontSize: 14,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.black87,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  String _getMaskedAccountNumber() {
    final accountNumber =
        _selectedAccount?['account_number'] ?? _accountNumberController.text;
    if (accountNumber.length >= 4) {
      return '****${accountNumber.substring(accountNumber.length - 4)}';
    }
    return accountNumber;
  }

  String _getMaskedAccountName() {
    final accountName =
        _selectedAccount?['account_name'] ?? _validatedAccountName ?? '';
    if (accountName.length >= 4) {
      return '${accountName.substring(0, 4)}****';
    }
    return accountName;
  }

  void _showSuccessModal() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Green checkmark icon
              Container(
                width: 60,
                height: 60,
                decoration: const BoxDecoration(
                  color: Colors.green,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check,
                  color: Colors.white,
                  size: 32,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Your withdrawal is being processed',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Colors.black87,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.pop(context); // Return to previous screen
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Return',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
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

  Future<void> _processWithdrawal() async {
    if (_selectedBank == null && _selectedAccount == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a bank')),
      );
      return;
    }

    if (_accountNumberController.text.isEmpty && _selectedAccount == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter account number')),
      );
      return;
    }

    if (_amountController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter amount')),
      );
      return;
    }

    final amount = double.tryParse(_amountController.text);
    if (amount == null || amount < 100) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Minimum withdrawal amount is ₦100')),
      );
      return;
    }

    // Check if amount is over ₦50,000 and show BVN verification modal
    if (amount > 50000) {
      final bvnVerified = await _showBvnVerificationModal();
      if (!bvnVerified) {
        return; // User cancelled BVN verification
      }
    }

    // Show confirmation modal first
    final confirmed = await _showConfirmationModal();
    if (!confirmed) {
      return;
    }

    // Smart PIN handling based on current status
    await _handlePinFlow(amount);
  }

  Future<void> _handlePinFlow(double amount) async {
    // Step 1: Initiate withdrawal and get OTP
    await _initiateWithdrawal(amount);
  }

  Future<void> _initiateWithdrawal(double amount) async {
    setState(() {
      _isWithdrawing = true;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      _apiService.setAuthToken(authProvider.token ?? '');

      // Prepare withdrawal request
      Map<String, dynamic> withdrawalRequest = {
        'amount': amount.toString(),
      };

      if (_hasSelectedAccount && _selectedAccount != null) {
        // Using saved account
        final id = _selectedAccount!['id'];
        final bankAccountId = id is String ? int.tryParse(id) : id as int;
        if (bankAccountId != null) {
          withdrawalRequest['saved_bank_id'] = bankAccountId.toString();
        }
      } else {
        // Using new account details
        if (_selectedBank != null) {
          withdrawalRequest['bank_code'] = _selectedBank!['code'];
        }
        withdrawalRequest['account_number'] =
            _accountNumberController.text.trim();
        if (_validatedAccountName != null) {
          withdrawalRequest['account_name'] = _validatedAccountName!;
        }
      }

      // Add BVN for large withdrawals (over 350,000)
      if (amount > 350000) {
        // You might want to get BVN from user profile or ask for it
        // For now, we'll skip BVN requirement
      }

      // Call withdrawal step 1
      await _apiService.withdrawStep1(
        amount: withdrawalRequest['amount'],
        bankCode: withdrawalRequest['bank_code'],
        accountNumber: withdrawalRequest['account_number'],
        accountName: withdrawalRequest['account_name'],
        savedBankId: withdrawalRequest['saved_bank_id'] != null
            ? int.tryParse(withdrawalRequest['saved_bank_id'])
            : null,
      );

      // Show OTP input screen
      final otpVerified = await _promptForOtp();
      if (otpVerified != true) {
        return; // User cancelled or OTP verification failed
      }

      // Get OTP code from user input
      final otpCode = _getOtpCode();

      // Check PIN status before step 2
      if (_hasPin == null) {
        await _checkPinStatus();
      }

      if (_hasPin == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to verify PIN status. Please try again.'),
          ),
        );
        return;
      }

      // Step 2: Complete withdrawal with OTP and PIN
      await _completeWithdrawal(otpCode);
    } catch (e) {
      if (mounted) {
        String errorMessage = e.toString();
        if (errorMessage.contains('OTP has expired')) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('OTP has expired. Please try again.'),
              backgroundColor: Colors.orange,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Withdrawal failed: $errorMessage'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } finally {
      setState(() {
        _isWithdrawing = false;
      });
    }
  }

  Future<void> _completeWithdrawal(String otpCode) async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      _apiService.setAuthToken(authProvider.token ?? '');

      if (_hasPin == false) {
        // User doesn't have a PIN, create one first
        await _createPinForWithdrawal(otpCode);
      } else {
        // User has a PIN, verify it
        await _verifyPinForWithdrawal(otpCode);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Withdrawal failed: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _createPinForWithdrawal(String otpCode) async {
    // Create PIN
    final pin = await _promptForCreatePin();
    if (pin == null) {
      return;
    }

    // Confirm PIN
    final confirmPin = await _promptForConfirmPin();
    if (confirmPin == null) {
      return;
    }

    if (pin != confirmPin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('PINs do not match. Please try again.')),
      );
      return;
    }

    // Complete withdrawal with OTP and new PIN
    await _finalizeWithdrawal(otpCode, pin, confirmPin);
  }

  Future<void> _verifyPinForWithdrawal(String otpCode) async {
    // Verify PIN
    final pin = await _promptForPin();
    if (pin == null) {
      return;
    }

    // Complete withdrawal with OTP and existing PIN
    await _finalizeWithdrawal(otpCode, pin, null);
  }

  Future<void> _finalizeWithdrawal(
      String otpCode, String pin, String? confirmPin) async {
    setState(() {
      _isWithdrawing = true;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      _apiService.setAuthToken(authProvider.token ?? '');

      // Call withdrawal step 2
      await _apiService.withdrawStep2(
        otpCode: otpCode,
        pin: pin,
        confirmPin: confirmPin,
      );

      if (mounted) {
        // Refresh wallet balance and transactions after successful withdrawal
        final walletProvider =
            Provider.of<WalletProvider>(context, listen: false);
        final transactionsProvider =
            Provider.of<TransactionsProvider>(context, listen: false);

        // Refresh balance and transactions
        await Future.wait([
          walletProvider.forceRefreshBalance(authToken: authProvider.token),
          transactionsProvider.refreshTransactions(
              authToken: authProvider.token),
        ]);

        // Clear saved accounts cache since withdrawal might create a new saved account
        _cacheService.clearCache(CacheKeys.savedAccounts);

        // Show success modal
        _showSuccessModal();
      }
    } catch (e) {
      if (mounted) {
        String errorMessage = e.toString();
        if (errorMessage.contains('OTP has expired')) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('OTP has expired. Please try again.'),
              backgroundColor: Colors.orange,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Withdrawal failed: $errorMessage'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } finally {
      setState(() {
        _isWithdrawing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final walletProvider = Provider.of<WalletProvider>(context);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back, color: Colors.black),
        ),
        title: const Text(
          'Withdraw',
          style: TextStyle(
            color: Colors.black,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Balance section
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.lightBlue.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Balance: ₦${walletProvider.balance.toStringAsFixed(2).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},')}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Withdrawable Balance: ₦${walletProvider.balance.toStringAsFixed(2).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},')}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Bank selection
            if (!_hasSelectedAccount) ...[
              GestureDetector(
                onTap: _showBankSelection,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      _selectedBank != null &&
                              _selectedBank!['logo'] != null &&
                              _selectedBank!['logo'].toString().isNotEmpty
                          ? Container(
                              width: 24,
                              height: 24,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: CachedNetworkImage(
                                  imageUrl: _selectedBank!['logo'],
                                  width: 24,
                                  height: 24,
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) => const Icon(
                                    Icons.account_balance,
                                    color: Colors.blue,
                                    size: 24,
                                  ),
                                  errorWidget: (context, url, error) =>
                                      const Icon(
                                    Icons.account_balance,
                                    color: Colors.blue,
                                    size: 24,
                                  ),
                                ),
                              ),
                            )
                          : const Icon(
                              Icons.account_balance,
                              color: Colors.blue,
                            ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _selectedBank != null
                              ? _selectedBank!['name'] ?? 'Select a Bank'
                              : 'Select a Bank',
                          style: TextStyle(
                            fontSize: 16,
                            color: _selectedBank != null
                                ? Colors.black
                                : Colors.grey.shade600,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.keyboard_arrow_down,
                        color: Colors.grey,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Account number input
              TextField(
                controller: _accountNumberController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.person, color: Colors.grey),
                  hintText: 'Account Number',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Colors.blue),
                  ),
                ),
                onChanged: (v) async {
                  // Debounced-like simple trigger for validation
                  if (v.length <= 10) {
                    await _validateAccountIfReady(v);
                  }
                },
              ),
              const SizedBox(height: 8),
              if (_isValidatingAccount)
                Row(
                  children: [
                    SizedBox(
                        height: 16,
                        width: 16,
                        child: const CircularProgressIndicator(strokeWidth: 2)),
                    const SizedBox(width: 8),
                    const Text('Validating account...'),
                  ],
                )
              else if (_validatedAccountName != null)
                Row(
                  children: [
                    const Icon(Icons.check_circle,
                        color: Colors.green, size: 18),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Account Name: $_validatedAccountName',
                        style:
                            const TextStyle(fontSize: 12, color: Colors.green),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                )
              else if (_validationError != null)
                Row(
                  children: [
                    const Icon(Icons.error_outline,
                        color: Colors.orange, size: 18),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Account validation failed',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.orange,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (_validationError!.contains(
                              'Account name does not match your registered name'))
                            GestureDetector(
                              onTap: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Account name mismatch',
                                          style: TextStyle(
                                              fontWeight: FontWeight.w600),
                                        ),
                                        const SizedBox(height: 4),
                                        const Text(
                                          'Please update your profile name to match your bank account name',
                                        ),
                                      ],
                                    ),
                                    backgroundColor: Colors.orange.shade700,
                                    duration: const Duration(seconds: 5),
                                    action: SnackBarAction(
                                      label: 'Update Profile',
                                      textColor: Colors.white,
                                      onPressed: () {
                                        Navigator.pushNamed(
                                            context, '/profile');
                                      },
                                    ),
                                  ),
                                );
                              },
                              child: Text(
                                'Tap to update profile name',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.blue.shade600,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),

              // Switch Bank Account button
              const SizedBox(height: 12),
              GestureDetector(
                onTap: _showSwitchBankAccountModal,
                child: Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.blue.shade200),
                    borderRadius: BorderRadius.circular(8),
                    color: Colors.blue.shade50,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.swap_horiz,
                        color: Colors.blue.shade700,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Switch Bank Account',
                        style: TextStyle(
                          color: Colors.blue.shade700,
                          fontWeight: FontWeight.w500,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ] else ...[
              // Selected account display
              GestureDetector(
                onTap: _showAccountSelection,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.account_balance,
                        color: Colors.blue,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _selectedAccount!['bank_name'],
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              _selectedAccount!['account_number'],
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.keyboard_arrow_down,
                        color: Colors.grey,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 8),

              // Switch Bank Account button
              TextButton(
                onPressed: _showAccountSelection,
                child: const Text(
                  'Switch Bank Account',
                  style: TextStyle(
                    color: Colors.blue,
                    fontSize: 14,
                  ),
                ),
              ),
            ],

            const SizedBox(height: 16),

            // Amount input
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Amount (₦)',
                hintText: 'min 100',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Colors.blue),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Terms
            const Text(
              '1. Minimum per transaction is ₦100',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
            const Text(
              '2. Maximum per transaction is ₦1,000,000.00',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),

            const SizedBox(height: 16),

            // PIN Status Indicator
            if (_isCheckingPin)
              const Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Checking PIN status...',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              )
            else if (_hasPin == true)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green.shade200),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle,
                      color: Colors.green.shade600,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'PIN is set up',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.green.shade700,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              )
            else if (_hasPin == false)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Colors.orange.shade600,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'You will need to create a PIN',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.orange.shade700,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 16),

            // Confirm button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isWithdrawing ? null : _processWithdrawal,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  disabledBackgroundColor: Colors.grey.shade300,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: _isWithdrawing
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        'Confirm',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
