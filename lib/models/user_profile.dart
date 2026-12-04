class UserProfile {
  final String name;
  final double openingBalance;
  final String defaultPaymentMode;
  final bool isOnboarded;

  const UserProfile({
    required this.name,
    this.openingBalance = 0,
    this.defaultPaymentMode = 'UPI',
    this.isOnboarded = false,
  });

  UserProfile copyWith({
    String? name,
    double? openingBalance,
    String? defaultPaymentMode,
    bool? isOnboarded,
  }) {
    return UserProfile(
      name: name ?? this.name,
      openingBalance: openingBalance ?? this.openingBalance,
      defaultPaymentMode: defaultPaymentMode ?? this.defaultPaymentMode,
      isOnboarded: isOnboarded ?? this.isOnboarded,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'opening_balance': openingBalance,
        'default_payment_mode': defaultPaymentMode,
        'is_onboarded': isOnboarded,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        name: (json['name'] as String?)?.trim() ?? '',
        openingBalance: (json['opening_balance'] as num?)?.toDouble() ?? 0,
        defaultPaymentMode:
            (json['default_payment_mode'] as String?) ?? 'UPI',
        isOnboarded: json['is_onboarded'] as bool? ?? false,
      );
}
