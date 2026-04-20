import 'dart:convert';

class UserProfile {
  final int id;
  final String uid;
  final String fullname;
  final String email;
  final String phoneNumber;
  final String? referralCode;
  final String createdAt;
  final String updatedAt;
  final double walletBalance;
  final bool isVerified;
  final bool emailVerified;
  final bool smsOtpVerified;
  final bool isActive;

  UserProfile({
    required this.id,
    required this.uid,
    required this.fullname,
    required this.email,
    required this.phoneNumber,
    this.referralCode,
    required this.createdAt,
    required this.updatedAt,
    required this.walletBalance,
    required this.isVerified,
    required this.emailVerified,
    required this.smsOtpVerified,
    required this.isActive,
  });

  // Split fullname into first and last name
  String get firstName => fullname.split(' ').first;
  String get lastName => fullname.split(' ').length > 1
      ? fullname.split(' ').skip(1).join(' ')
      : '';

  // Format phone number for display (you can customize this as needed)
  String get formattedPhoneNumber {
    if (phoneNumber.length > 8) {
      return phoneNumber.replaceRange(
          4, phoneNumber.length - 4, '*' * (phoneNumber.length - 8));
    }
    return phoneNumber;
  }

  // Parse wallet balance safely from different data types
  static double _parseWalletBalance(dynamic balance) {
    if (balance == null) return 0.0;

    if (balance is int) {
      return balance.toDouble();
    } else if (balance is double) {
      return balance;
    } else if (balance is String) {
      final parsedBalance = double.tryParse(balance);
      return parsedBalance ?? 0.0;
    } else {
      return 0.0;
    }
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] ?? 0,
      uid: json['uid'] ?? '',
      fullname: json['fullname'] ?? '',
      email: json['email'] ?? '',
      phoneNumber: json['phone_number'] ?? '',
      referralCode: json['referral_code'],
      createdAt: json['createdAt'] ?? '',
      updatedAt: json['updatedAt'] ?? '',
      walletBalance: _parseWalletBalance(json['wallet_balance']),
      isVerified: json['is_verified'] ?? false,
      emailVerified: json['email_verified'] ?? false,
      smsOtpVerified: json['sms_otp_verified'] ?? false,
      isActive: json['is_active'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'uid': uid,
      'fullname': fullname,
      'email': email,
      'phone_number': phoneNumber,
      'referral_code': referralCode,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
      'wallet_balance': walletBalance,
      'is_verified': isVerified,
      'email_verified': emailVerified,
      'sms_otp_verified': smsOtpVerified,
      'is_active': isActive,
    };
  }

  @override
  String toString() {
    return jsonEncode(toJson());
  }
}
