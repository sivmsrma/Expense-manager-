class UserProfile {
  final String name;
  final double openingBalance;
  final String defaultPaymentMode;
  final bool isOnboarded;
  final String themeKey;
  final String? pinHash;
  final bool biometricEnabled;

  const UserProfile({
    required this.name,
    this.openingBalance = 0,
    this.defaultPaymentMode = 'UPI',
    this.isOnboarded = false,
    this.themeKey = 'coral_purple',
    this.pinHash,
    this.biometricEnabled = false,
  });

  bool get hasPinLock => pinHash != null && pinHash!.isNotEmpty;
  bool get isAppLockEnabled => hasPinLock || biometricEnabled;

  UserProfile copyWith({
    String? name,
    double? openingBalance,
    String? defaultPaymentMode,
    bool? isOnboarded,
    String? themeKey,
    String? pinHash,
    bool clearPinHash = false,
    bool? biometricEnabled,
  }) {
    return UserProfile(
      name: name ?? this.name,
      openingBalance: openingBalance ?? this.openingBalance,
      defaultPaymentMode: defaultPaymentMode ?? this.defaultPaymentMode,
      isOnboarded: isOnboarded ?? this.isOnboarded,
      themeKey: themeKey ?? this.themeKey,
      pinHash: clearPinHash ? null : (pinHash ?? this.pinHash),
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'opening_balance': openingBalance,
        'default_payment_mode': defaultPaymentMode,
        'is_onboarded': isOnboarded,
        'theme_key': themeKey,
        'pin_hash': pinHash,
        'biometric_enabled': biometricEnabled,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        name: (json['name'] as String?)?.trim() ?? '',
        openingBalance: (json['opening_balance'] as num?)?.toDouble() ?? 0,
        defaultPaymentMode:
            (json['default_payment_mode'] as String?) ?? 'UPI',
        isOnboarded: json['is_onboarded'] as bool? ?? false,
        themeKey: (json['theme_key'] as String?) ?? 'coral_purple',
        pinHash: json['pin_hash'] as String?,
        biometricEnabled: json['biometric_enabled'] as bool? ?? false,
      );
}
