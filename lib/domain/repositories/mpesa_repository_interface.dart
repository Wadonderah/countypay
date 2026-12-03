/// M-Pesa payment repository interface
/// Defines contract for M-Pesa payment operations
abstract class MpesaRepositoryInterface {
  /// Initiate STK push for payment
  /// Returns transaction reference on success
  Future<MpesaPaymentResult> initiateSTKPush({
    required String phoneNumber,
    required double amount,
    required String accountReference,
    required String transactionDesc,
  });

  /// Query payment status
  Future<MpesaPaymentStatus> queryPaymentStatus(String checkoutRequestId);

  /// Validate phone number for M-Pesa
  bool validatePhoneNumber(String phoneNumber);

  /// Format phone number to M-Pesa format (254XXXXXXXXX)
  String formatPhoneNumber(String phoneNumber);

  /// Check if M-Pesa is available
  Future<bool> isMpesaAvailable();
}

/// M-Pesa payment result
class MpesaPaymentResult {
  final bool success;
  final String? checkoutRequestId;
  final String? merchantRequestId;
  final String? responseCode;
  final String? responseDescription;
  final String? customerMessage;

  const MpesaPaymentResult({
    required this.success,
    this.checkoutRequestId,
    this.merchantRequestId,
    this.responseCode,
    this.responseDescription,
    this.customerMessage,
  });

  factory MpesaPaymentResult.fromJson(Map<String, dynamic> json) {
    return MpesaPaymentResult(
      success: json['success'] as bool? ?? false,
      checkoutRequestId: json['CheckoutRequestID'] as String?,
      merchantRequestId: json['MerchantRequestID'] as String?,
      responseCode: json['ResponseCode'] as String?,
      responseDescription: json['ResponseDescription'] as String?,
      customerMessage: json['CustomerMessage'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'CheckoutRequestID': checkoutRequestId,
      'MerchantRequestID': merchantRequestId,
      'ResponseCode': responseCode,
      'ResponseDescription': responseDescription,
      'CustomerMessage': customerMessage,
    };
  }

  @override
  String toString() {
    return 'MpesaPaymentResult(success: $success, checkoutRequestId: $checkoutRequestId)';
  }
}

/// M-Pesa payment status
class MpesaPaymentStatus {
  final String resultCode;
  final String resultDesc;
  final String? mpesaReceiptNumber;
  final double? amount;
  final String? phoneNumber;
  final DateTime? transactionDate;

  const MpesaPaymentStatus({
    required this.resultCode,
    required this.resultDesc,
    this.mpesaReceiptNumber,
    this.amount,
    this.phoneNumber,
    this.transactionDate,
  });

  bool get isSuccess => resultCode == '0';
  bool get isPending => resultCode == '1032';
  bool get isCancelled => resultCode == '1037';
  bool get isFailed => !isSuccess && !isPending;

  factory MpesaPaymentStatus.fromJson(Map<String, dynamic> json) {
    return MpesaPaymentStatus(
      resultCode: json['ResultCode'] as String,
      resultDesc: json['ResultDesc'] as String,
      mpesaReceiptNumber: json['MpesaReceiptNumber'] as String?,
      amount: json['Amount'] != null
          ? (json['Amount'] as num).toDouble()
          : null,
      phoneNumber: json['PhoneNumber'] as String?,
      transactionDate: json['TransactionDate'] != null
          ? DateTime.parse(json['TransactionDate'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'ResultCode': resultCode,
      'ResultDesc': resultDesc,
      'MpesaReceiptNumber': mpesaReceiptNumber,
      'Amount': amount,
      'PhoneNumber': phoneNumber,
      'TransactionDate': transactionDate?.toIso8601String(),
    };
  }

  @override
  String toString() {
    return 'MpesaPaymentStatus(code: $resultCode, desc: $resultDesc, receipt: $mpesaReceiptNumber)';
  }
}

// Made with Bob
