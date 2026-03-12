class UserModel {
  final int? id;
  final String name;
  final String email;
  final String? phone;
  final String? phoneCode;
  final String? avatar; // URL de l'image de profil
  final String? createdAt;

  const UserModel({
    this.id,
    required this.name,
    required this.email,
    this.phone,
    this.phoneCode,
    this.avatar,
    this.createdAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as int?,
      name: (json['name'] ?? json['username'] ?? '') as String,
      email: (json['email'] ?? '') as String,
      // API retourne "phone", ancien format peut retourner "phone_number"
      phone: (json['phone'] ?? json['phone_number']) as String?,
      phoneCode: json['phone_code'] as String?,
      // API retourne "image", ancien format peut retourner "avatar"
      avatar: (json['image'] ?? json['avatar']) as String?,
      createdAt: json['created_at'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'phone': phone,
    'phone_code': phoneCode,
    'image': avatar,
  };

  UserModel copyWith({
    int? id,
    String? name,
    String? email,
    String? phone,
    String? phoneCode,
    String? avatar,
    String? createdAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      phoneCode: phoneCode ?? this.phoneCode,
      avatar: avatar ?? this.avatar,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  String get initials {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserModel &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          email == other.email;

  @override
  int get hashCode => id.hashCode ^ email.hashCode;
}

class LoginRequest {
  final String email;
  final String password;

  const LoginRequest({required this.email, required this.password});

  Map<String, dynamic> toJson() => {'email': email, 'password': password};
}

class RegisterRequest {
  final String name;
  final String email;
  final String password;

  const RegisterRequest({
    required this.name,
    required this.email,
    required this.password,
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'email': email,
    'password': password,
  };
}

class AuthResponse {
  final String token;
  final UserModel? user;

  const AuthResponse({required this.token, this.user});

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    // Support multiple API response formats
    final token =
        (json['token'] ??
            json['access_token'] ??
            json['data']?['token'] ??
            '') as String;

    UserModel? user;
    if (json['user'] != null) {
      user = UserModel.fromJson(json['user'] as Map<String, dynamic>);
    } else if (json['data'] is Map) {
      final data = json['data'] as Map<String, dynamic>;
      if (data['user'] != null) {
        user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
      } else {
        user = UserModel.fromJson(data);
      }
    }

    return AuthResponse(token: token, user: user);
  }
}
