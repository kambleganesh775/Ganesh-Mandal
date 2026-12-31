class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    required this.fullName,
    required this.phone,
    required this.role,
    required this.preferredLanguage,
    required this.approvalStatus,
    required this.permissions,
    this.approvedAt,
  });

  final String id;
  final String email;
  final String fullName;
  final String phone;
  final String role; // 'admin', 'treasurer', 'collector', 'member'
  final String preferredLanguage;
  final String approvalStatus; // 'pending', 'approved', 'rejected'
  final Map<String, bool> permissions;
  final DateTime? approvedAt;

  bool get isApproved => approvalStatus == 'approved';
  bool get isPending => approvalStatus == 'pending';
  bool get isRejected => approvalStatus == 'rejected';
  bool get isAdmin => isApproved && role == 'admin';

  bool hasPermission(String key) {
    if (!isApproved) return false;
    if (role == 'admin') return true;
    return permissions[key] == true;
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final rawPerms = json['permissions'];
    final parsedPerms = <String, bool>{};
    if (rawPerms is Map) {
      for (final entry in rawPerms.entries) {
        parsedPerms[entry.key.toString()] = entry.value == true;
      }
    }

    return UserProfile(
      id: json['id'] as String,
      email: (json['email'] as String?) ?? '',
      fullName: (json['full_name'] as String?) ?? '',
      phone: (json['phone'] as String?) ?? '',
      role: (json['role'] as String?) ?? 'member',
      preferredLanguage: (json['preferred_language'] as String?) ?? 'mr',
      approvalStatus: (json['approval_status'] as String?) ?? 'pending',
      permissions: parsedPerms,
      approvedAt: json['approved_at'] != null
          ? DateTime.tryParse(json['approved_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toUpdateJson() => {
        'full_name': fullName.trim(),
        'phone': phone.trim(),
        'preferred_language': preferredLanguage,
      };
}
