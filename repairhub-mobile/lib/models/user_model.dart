import '../core/network/api_config.dart';

enum UserRole {
  user,
  admin;

  String get label => switch (this) {
        UserRole.user => 'Pelanggan',
        UserRole.admin => 'Admin / Teknisi',
      };
}

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.phone,
    this.address,
    this.avatarUrl,
  });

  factory AppUser.fromJson(Map<String, dynamic> json, {String? baseUrl}) {
    final roleStr = (json['role'] ?? 'user').toString().toLowerCase();
    return AppUser(
      id: ApiConfig.parseInt(json['id']),
      name: (json['name'] ?? 'Pengguna').toString(),
      email: (json['email'] ?? '').toString(),
      role: roleStr == 'admin' ? UserRole.admin : UserRole.user,
      phone: json['phone']?.toString(),
      address: json['address']?.toString(),
      avatarUrl: ApiConfig.resolveMediaUrl(
        json['avatar_url']?.toString(),
        baseUrl,
      ),
    );
  }

  final int id;
  final String name;
  final String email;
  final UserRole role;
  final String? phone;
  final String? address;
  final String? avatarUrl;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'email': email,
        'role': role == UserRole.admin ? 'admin' : 'user',
        'phone': phone,
        'address': address,
        'avatar_url': avatarUrl,
      };

  String get initials {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return 'RH';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  String get firstName {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    return parts.isEmpty ? 'Pelanggan' : parts.first;
  }

  AppUser copyWith({
    String? name,
    String? email,
    UserRole? role,
    String? phone,
    bool clearPhone = false,
    String? address,
    bool clearAddress = false,
    String? avatarUrl,
    bool clearAvatar = false,
  }) {
    return AppUser(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      phone: clearPhone ? null : (phone ?? this.phone),
      address: clearAddress ? null : (address ?? this.address),
      avatarUrl: clearAvatar ? null : (avatarUrl ?? this.avatarUrl),
    );
  }
}
