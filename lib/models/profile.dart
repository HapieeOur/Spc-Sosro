import 'package:spc_sosro/core/constants/app_constants.dart';

class Profile {
  final String id;
  final String email;
  final String fullName;
  final AppRole role;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Profile({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Profile.fromJson(Map<String, dynamic> json) {
    final rawRole = json['role']?.toString().trim().toLowerCase() ?? '';
    final createdAt = json['created_at'] != null
        ? (DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now())
        : DateTime.now();
    final updatedAt = json['updated_at'] != null
        ? (DateTime.tryParse(json['updated_at'].toString()) ?? createdAt)
        : createdAt;

    return Profile(
      id: json['id'].toString(),
      email: json['email']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? 'Pengguna',
      role: AppRole.values.firstWhere(
        (e) => e.name == rawRole,
        orElse: () => AppRole.operator,
      ),
      isActive: json['is_active'] == true,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'full_name': fullName,
      'role': role.name,
      'is_active': isActive,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}
