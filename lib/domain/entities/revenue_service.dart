/// A county-configured service that can be paid for through CountyPay.
class RevenueService {
  final String id;
  final String countyId;
  final String name;
  final String? description;
  final int amountMinor;
  final String currency;
  final String serviceType;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const RevenueService({
    required this.id,
    required this.countyId,
    required this.name,
    this.description,
    required this.amountMinor,
    this.currency = 'KES',
    required this.serviceType,
    required this.isActive,
    this.createdAt,
    this.updatedAt,
  });

  /// Compatibility view for existing display code. Use [amountMinor] for
  /// comparisons and calculations to avoid floating-point money arithmetic.
  double get amount => amountMinor / 100;

  factory RevenueService.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final countyId = json['countyId'] ?? json['county_id'];
    final rawMinor = json['amountMinor'] ?? json['amount_minor'];
    final rawLegacyAmount = json['amount'];
    final amountMinor = rawMinor is num && rawMinor == rawMinor.toInt()
        ? rawMinor.toInt()
        : rawLegacyAmount is num
        ? (rawLegacyAmount * 100).round()
        : null;
    if (id == null ||
        countyId == null ||
        amountMinor == null ||
        amountMinor < 0) {
      throw const FormatException(
        'RevenueService JSON must include id, countyId, and amountMinor',
      );
    }

    final currency = (json['currency'] as String? ?? 'KES').trim();
    if (currency != 'KES') {
      throw const FormatException('RevenueService currency must be KES');
    }

    return RevenueService(
      id: id.toString(),
      countyId: countyId.toString(),
      name: json['name'] as String,
      description: json['description'] as String?,
      amountMinor: amountMinor,
      currency: currency,
      serviceType: (json['serviceType'] ?? json['service_type']) as String,
      isActive: json['isActive'] as bool? ?? json['is_active'] as bool? ?? true,
      createdAt: _parseDate(json['createdAt'] ?? json['created_at']),
      updatedAt: _parseDate(json['updatedAt'] ?? json['updated_at']),
    );
  }

  /// Serialize the canonical API representation.
  Map<String, dynamic> toJson() => {
    'id': id,
    'countyId': countyId,
    'name': name,
    'description': description,
    'amountMinor': amountMinor,
    'currency': currency,
    'serviceType': serviceType,
    'isActive': isActive,
    'createdAt': createdAt?.toIso8601String(),
    'updatedAt': updatedAt?.toIso8601String(),
  };

  String get formattedAmount =>
      '$currency ${amountMinor ~/ 100}.${(amountMinor % 100).abs().toString().padLeft(2, '0')}';

  RevenueService copyWith({
    String? id,
    String? countyId,
    String? name,
    String? description,
    int? amountMinor,
    String? currency,
    String? serviceType,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => RevenueService(
    id: id ?? this.id,
    countyId: countyId ?? this.countyId,
    name: name ?? this.name,
    description: description ?? this.description,
    amountMinor: amountMinor ?? this.amountMinor,
    currency: currency ?? this.currency,
    serviceType: serviceType ?? this.serviceType,
    isActive: isActive ?? this.isActive,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RevenueService &&
          other.id == id &&
          other.countyId == countyId &&
          other.name == name &&
          other.description == description &&
          other.amountMinor == amountMinor &&
          other.currency == currency &&
          other.serviceType == serviceType &&
          other.isActive == isActive &&
          other.createdAt == createdAt &&
          other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(
    id,
    countyId,
    name,
    description,
    amountMinor,
    currency,
    serviceType,
    isActive,
    createdAt,
    updatedAt,
  );

  @override
  String toString() =>
      'RevenueService(id: $id, name: $name, amountMinor: $amountMinor, type: $serviceType)';

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString());
  }
}
