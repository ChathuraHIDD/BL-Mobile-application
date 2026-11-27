import 'package:cloud_firestore/cloud_firestore.dart';

/// Stored at users/{uid}.
class UserProfile {
  final String uid;
  final String displayName;
  final String? email;
  final String? phone;
  final DateTime? createdAt;

  const UserProfile({
    required this.uid,
    required this.displayName,
    this.email,
    this.phone,
    this.createdAt,
  });

  factory UserProfile.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? const {};
    return UserProfile(
      uid: d.id,
      displayName: (m['displayName'] as String?) ?? '',
      email: m['email'] as String?,
      phone: m['phone'] as String?,
      createdAt: (m['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  String get initials {
    final parts = displayName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'BL';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  /// What the user signed up with, for display.
  String get contact => phone ?? email ?? '';
}
