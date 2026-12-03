/// User entity representing a system user
class User {
  final String id;
  final String email;
  final String name;
  final String role; // 'officer', 'supervisor', 'cfo', or controlled 'admin'
  final String countyId;
  final String? wardId; // Optional, only for officers
  final String? phoneNumber;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const User({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    required this.countyId,
    this.wardId,
    this.phoneNumber,
    required this.isActive,
    required this.createdAt,
    this.updatedAt,
  });

  /// Create User from JSON
  factory User.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final countyId = json['countyId'];
    final wardId = json['wardId'];
    if (id == null || countyId == null) {
      throw const FormatException('User JSON must include id and countyId');
    }

    return User(
      id: id.toString(),
      email: json['email'] as String,
      name: json['name'] as String,
      role: json['role'] as String,
      countyId: countyId.toString(),
      wardId: wardId == null ? null : wardId.toString(),
      phoneNumber: json['phoneNumber'] as String?,
      isActive: json['isActive'] as bool? ?? true,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : null,
    );
  }

  /// Convert User to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'role': role,
      'countyId': countyId,
      'wardId': wardId,
      'phoneNumber': phoneNumber,
      'isActive': isActive,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  /// Check if user is an officer
  bool get isOfficer => role == 'officer';

  /// Check if user is a supervisor
  bool get isSupervisor => role == 'supervisor';

  /// Check if user is a CFO
  bool get isCFO => role == 'cfo';

  /// Create a copy with updated fields
  User copyWith({
    String? id,
    String? email,
    String? name,
    String? role,
    String? countyId,
    String? wardId,
    String? phoneNumber,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return User(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      role: role ?? this.role,
      countyId: countyId ?? this.countyId,
      wardId: wardId ?? this.wardId,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is User &&
        other.id == id &&
        other.email == email &&
        other.name == name &&
        other.role == role &&
        other.countyId == countyId &&
        other.wardId == wardId &&
        other.phoneNumber == phoneNumber &&
        other.isActive == isActive &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode {
    return Object.hash(
      id,
      email,
      name,
      role,
      countyId,
      wardId,
      phoneNumber,
      isActive,
      createdAt,
      updatedAt,
    );
  }

  @override
  String toString() {
    return 'User(id: $id, email: $email, name: $name, role: $role, countyId: $countyId, wardId: $wardId)';
  }
}

// Made with Bob
