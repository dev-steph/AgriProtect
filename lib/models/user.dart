import '../utils/json_utils.dart';

class AppUser {
  final String id;
  final String phoneNumber;
  final String role;

  const AppUser({
    required this.id,
    required this.phoneNumber,
    required this.role,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: parseString(json['id']),
      phoneNumber: parseString(json['phoneNumber']),
      role: parseString(json['role']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'phoneNumber': phoneNumber,
        'role': role,
      };

  bool get isFarmer => role == 'FARMER';
  bool get isInsurerAdmin => role == 'INSURER_ADMIN';
  bool get isSuperAdmin => role == 'SUPER_ADMIN';
  bool get isPiaAuditor => role == 'PIA_AUDITOR';
  bool get isCoopAdmin => role == 'COOP_ADMIN';

  bool get isAdminLike =>
      isInsurerAdmin || isSuperAdmin || isPiaAuditor || isCoopAdmin;
}
