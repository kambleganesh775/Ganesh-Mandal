class UserProfile {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.role,
    required this.preferredLanguage,
  });

  final String id;
  final String fullName;
  final String phone;
  final String role;
  final String preferredLanguage;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      fullName: (json['full_name'] as String?) ?? '',
      phone: (json['phone'] as String?) ?? '',
      role: (json['role'] as String?) ?? 'member',
      preferredLanguage: (json['preferred_language'] as String?) ?? 'mr',
    );
  }

  Map<String, dynamic> toUpdateJson() => {
        'full_name': fullName.trim(),
        'phone': phone.trim(),
        'preferred_language': preferredLanguage,
      };
}
