/// Ward entity representing an administrative ward within a county
class Ward {
  final String id;
  final String countyId;
  final String name;
  final String code;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const Ward({
    required this.id,
    required this.countyId,
    required this.name,
    required this.code,
    required this.isActive,
    required this.createdAt,
    this.updatedAt,
  });

  /// Create Ward from JSON
  factory Ward.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final countyId = json['countyId'];
    if (id == null || countyId == null) {
      throw const FormatException('Ward JSON must include id and countyId');
    }

    return Ward(
      id: id.toString(),
      countyId: countyId.toString(),
      name: json['name'] as String,
      code: json['code'] as String,
      isActive: json['isActive'] as bool? ?? true,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : null,
    );
  }

  /// Convert Ward to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'countyId': countyId,
      'name': name,
      'code': code,
      'isActive': isActive,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  /// Create a copy with updated fields
  Ward copyWith({
    String? id,
    String? countyId,
    String? name,
    String? code,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Ward(
      id: id ?? this.id,
      countyId: countyId ?? this.countyId,
      name: name ?? this.name,
      code: code ?? this.code,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is Ward &&
        other.id == id &&
        other.countyId == countyId &&
        other.name == name &&
        other.code == code &&
        other.isActive == isActive &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode {
    return Object.hash(
      id,
      countyId,
      name,
      code,
      isActive,
      createdAt,
      updatedAt,
    );
  }

  @override
  String toString() {
    return 'Ward(id: $id, name: $name, code: $code, countyId: $countyId)';
  }
}

// Made with Bob
