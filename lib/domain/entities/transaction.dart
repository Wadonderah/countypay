/// A revenue collection transaction in the local store and v1 API.
///
/// [id] is the local row key. [serverId] is populated after the API accepts the
/// transaction; [clientTransactionId] stays stable across retries and is the
/// server idempotency key.
class Transaction {
  final String id;
  final String? serverId;
  final String clientTransactionId;
  final String transactionRef;
  final String countyId;
  final String officerId;
  final String wardId;
  final String serviceId;
  final String serviceName;
  final int amountMinor;
  final String currency;
  final String paymentMethod;
  final String paymentStatus;
  final String syncStatus;
  final String? payerName;
  final String? payerPhone;
  final String? receiptNumber;
  final String? notes;
  final DateTime? recordedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? syncedAt;

  const Transaction({
    required this.id,
    this.serverId,
    required this.clientTransactionId,
    required this.transactionRef,
    required this.countyId,
    required this.officerId,
    required this.wardId,
    required this.serviceId,
    required this.serviceName,
    required this.amountMinor,
    this.currency = 'KES',
    required this.paymentMethod,
    required this.paymentStatus,
    required this.syncStatus,
    this.payerName,
    this.payerPhone,
    this.receiptNumber,
    this.notes,
    this.recordedAt,
    this.createdAt,
    this.updatedAt,
    this.syncedAt,
  });

  /// Compatibility view for existing presentation code. Money is stored in
  /// integer minor units and should not be used for arithmetic.
  double get amount => amountMinor / 100;

  /// Compatibility view while presentation code is migrated to paymentStatus.
  String get status => paymentStatus;

  /// Compatibility view while presentation code is migrated to syncStatus.
  bool get isSynced => syncStatus == 'synced';

  String? get mpesaReceiptNumber => receiptNumber;

  factory Transaction.fromJson(Map<String, dynamic> json) {
    final rawServerId = json['id'] ?? json['serverId'] ?? json['server_id'];
    final rawClientId =
        json['clientTransactionId'] ??
        json['client_transaction_id'] ??
        rawServerId;
    if (rawClientId == null) {
      throw const FormatException(
        'Transaction JSON must include an identifier',
      );
    }

    final rawAmountMinor = json['amountMinor'] ?? json['amount_minor'];
    final rawLegacyAmount = json['amount'];
    final amountMinor =
        rawAmountMinor is num && rawAmountMinor == rawAmountMinor.toInt()
        ? rawAmountMinor.toInt()
        : rawLegacyAmount is num
        ? (rawLegacyAmount * 100).round()
        : null;
    if (amountMinor == null || amountMinor <= 0) {
      throw const FormatException(
        'Transaction JSON must include a positive amountMinor',
      );
    }
    if (amountMinor > 9007199254740991) {
      throw const FormatException(
        'Transaction amountMinor exceeds the supported safe integer range',
      );
    }

    final rawPaymentStatus =
        json['paymentStatus'] ?? json['payment_status'] ?? json['status'];
    final rawSyncStatus =
        json['syncStatus'] ??
        json['sync_status'] ??
        ((json['isSynced'] == true || json['is_synced'] == true)
            ? 'synced'
            : 'queued');
    final rawRecordedAt =
        json['recordedAt'] ??
        json['recorded_at'] ??
        json['createdAt'] ??
        json['created_at'];
    final rawCreatedAt =
        json['createdAt'] ??
        json['created_at'] ??
        json['receivedAt'] ??
        json['received_at'];

    final currency = (json['currency'] as String? ?? 'KES').trim();
    if (currency != 'KES') {
      throw const FormatException('Transaction currency must be KES');
    }

    return Transaction(
      id: rawClientId.toString(),
      serverId: rawServerId == null ? null : rawServerId.toString(),
      clientTransactionId: rawClientId.toString(),
      transactionRef:
          (json['transactionRef'] ?? json['transaction_ref'] ?? '') as String,
      countyId: _requiredId(json, 'countyId', 'county_id'),
      officerId: _requiredId(json, 'officerId', 'officer_id'),
      wardId: _requiredId(json, 'wardId', 'ward_id'),
      serviceId: _requiredId(json, 'serviceId', 'service_id'),
      serviceName:
          (json['serviceName'] ?? json['service_name'] ?? '') as String,
      amountMinor: amountMinor,
      currency: currency,
      paymentMethod:
          (json['paymentMethod'] ?? json['payment_method']) as String,
      paymentStatus: rawPaymentStatus as String? ?? 'pending',
      syncStatus: rawSyncStatus as String,
      payerName: json['payerName'] as String? ?? json['payer_name'] as String?,
      payerPhone:
          json['payerPhone'] as String? ?? json['payer_phone'] as String?,
      receiptNumber:
          json['receiptNumber'] as String? ??
          json['mpesaReceiptNumber'] as String? ??
          json['mpesa_receipt_number'] as String?,
      notes: json['notes'] as String?,
      recordedAt: _parseDate(rawRecordedAt),
      createdAt: _parseDate(rawCreatedAt),
      updatedAt: _parseDate(json['updatedAt'] ?? json['updated_at']),
      syncedAt: _parseDate(json['syncedAt'] ?? json['synced_at']),
    );
  }

  /// Serialize a full transaction response using the canonical camelCase API.
  Map<String, dynamic> toJson() => {
    'id': serverId ?? id,
    'clientTransactionId': clientTransactionId,
    'transactionRef': transactionRef,
    'countyId': countyId,
    'officerId': officerId,
    'wardId': wardId,
    'serviceId': serviceId,
    'serviceName': serviceName,
    'amountMinor': amountMinor,
    'currency': currency,
    'paymentMethod': paymentMethod,
    'paymentStatus': paymentStatus,
    'syncStatus': syncStatus,
    'payerName': payerName,
    'payerPhone': payerPhone,
    'receiptNumber': receiptNumber,
    'notes': notes,
    'recordedAt': recordedAt?.toIso8601String(),
    'createdAt': createdAt?.toIso8601String(),
    'updatedAt': updatedAt?.toIso8601String(),
  };

  /// Serialize the fields accepted by POST /transactions and POST /sync/batch.
  Map<String, dynamic> toCreateRequestJson() {
    final request = <String, dynamic>{
      'clientTransactionId': clientTransactionId,
      'serviceId': serviceId,
      'amountMinor': amountMinor,
      'currency': currency,
      'paymentMethod': paymentMethod,
      'payerName': payerName,
      'payerPhone': payerPhone,
      'notes': notes,
    };
    if (recordedAt != null) {
      request['recordedAt'] = recordedAt!.toUtc().toIso8601String();
    }
    return request;
  }

  bool get isPending => paymentStatus == 'pending';
  bool get isCompleted => paymentStatus == 'completed';
  bool get isFailed => paymentStatus == 'failed';
  bool get isDisputed => paymentStatus == 'disputed';
  bool get isMpesa => paymentMethod == 'mpesa';
  bool get isCash => paymentMethod == 'cash';
  bool get isCard => paymentMethod == 'card';

  Transaction copyWith({
    String? id,
    String? serverId,
    String? clientTransactionId,
    String? transactionRef,
    String? countyId,
    String? officerId,
    String? wardId,
    String? serviceId,
    String? serviceName,
    int? amountMinor,
    String? currency,
    String? paymentMethod,
    String? paymentStatus,
    String? syncStatus,
    String? payerName,
    String? payerPhone,
    String? receiptNumber,
    String? notes,
    DateTime? recordedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? syncedAt,
  }) => Transaction(
    id: id ?? this.id,
    serverId: serverId ?? this.serverId,
    clientTransactionId: clientTransactionId ?? this.clientTransactionId,
    transactionRef: transactionRef ?? this.transactionRef,
    countyId: countyId ?? this.countyId,
    officerId: officerId ?? this.officerId,
    wardId: wardId ?? this.wardId,
    serviceId: serviceId ?? this.serviceId,
    serviceName: serviceName ?? this.serviceName,
    amountMinor: amountMinor ?? this.amountMinor,
    currency: currency ?? this.currency,
    paymentMethod: paymentMethod ?? this.paymentMethod,
    paymentStatus: paymentStatus ?? this.paymentStatus,
    syncStatus: syncStatus ?? this.syncStatus,
    payerName: payerName ?? this.payerName,
    payerPhone: payerPhone ?? this.payerPhone,
    receiptNumber: receiptNumber ?? this.receiptNumber,
    notes: notes ?? this.notes,
    recordedAt: recordedAt ?? this.recordedAt,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    syncedAt: syncedAt ?? this.syncedAt,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Transaction &&
          other.id == id &&
          other.serverId == serverId &&
          other.clientTransactionId == clientTransactionId &&
          other.transactionRef == transactionRef &&
          other.countyId == countyId &&
          other.officerId == officerId &&
          other.wardId == wardId &&
          other.serviceId == serviceId &&
          other.serviceName == serviceName &&
          other.amountMinor == amountMinor &&
          other.currency == currency &&
          other.paymentMethod == paymentMethod &&
          other.paymentStatus == paymentStatus &&
          other.syncStatus == syncStatus &&
          other.payerName == payerName &&
          other.payerPhone == payerPhone &&
          other.receiptNumber == receiptNumber &&
          other.notes == notes &&
          other.recordedAt == recordedAt &&
          other.createdAt == createdAt &&
          other.updatedAt == updatedAt &&
          other.syncedAt == syncedAt;

  @override
  int get hashCode => Object.hashAll([
    id,
    serverId,
    clientTransactionId,
    transactionRef,
    countyId,
    officerId,
    wardId,
    serviceId,
    serviceName,
    amountMinor,
    currency,
    paymentMethod,
    paymentStatus,
    syncStatus,
    payerName,
    payerPhone,
    receiptNumber,
    notes,
    recordedAt,
    createdAt,
    updatedAt,
    syncedAt,
  ]);

  @override
  String toString() =>
      'Transaction(id: $id, ref: $transactionRef, amountMinor: $amountMinor, paymentStatus: $paymentStatus, syncStatus: $syncStatus)';

  static String _requiredId(
    Map<String, dynamic> json,
    String camel,
    String snake,
  ) {
    final value = json[camel] ?? json[snake];
    if (value == null) {
      throw FormatException('Transaction JSON must include $camel');
    }
    final id = value.toString();
    if (!RegExp(r'^[1-9][0-9]*$').hasMatch(id)) {
      throw FormatException('Transaction $camel must be a positive server ID');
    }
    return id;
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString());
  }
}
