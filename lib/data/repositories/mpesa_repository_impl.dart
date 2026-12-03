import '../../domain/repositories/mpesa_repository_interface.dart';
import '../remote/api_client.dart';
import '../remote/endpoints.dart';

/// Concrete implementation of [MpesaRepositoryInterface]
class MpesaRepositoryImpl implements MpesaRepositoryInterface {
  final ApiClient _apiClient;

  MpesaRepositoryImpl({required ApiClient apiClient}) : _apiClient = apiClient;

  @override
  Future<MpesaPaymentResult> initiateSTKPush({
    required String phoneNumber,
    required double amount,
    required String accountReference,
    required String transactionDesc,
  }) async {
    if (!await isMpesaAvailable()) {
      return const MpesaPaymentResult(
        success: false,
        customerMessage: 'M-Pesa is unavailable in this environment.',
      );
    }

    final formattedPhone = formatPhoneNumber(phoneNumber);
    final response = await _apiClient.post<Map<String, dynamic>>(
      Endpoints.mpesaStkPush,
      data: {
        'phoneNumber': formattedPhone,
        'amount': amount,
        'accountReference': accountReference,
        'transactionDesc': transactionDesc,
      },
    );

    final data = response.data;
    if (data == null) {
      return const MpesaPaymentResult(
        success: false,
        customerMessage: 'STK push initiation failed: empty server response',
      );
    }

    return MpesaPaymentResult.fromJson(data);
  }

  @override
  Future<MpesaPaymentStatus> queryPaymentStatus(
    String checkoutRequestId,
  ) async {
    if (!await isMpesaAvailable()) {
      return const MpesaPaymentStatus(
        resultCode: '-1',
        resultDesc: 'M-Pesa is unavailable in this environment.',
      );
    }

    final response = await _apiClient.get<Map<String, dynamic>>(
      Endpoints.mpesaQuery,
      queryParameters: {'checkoutRequestId': checkoutRequestId},
    );

    final data = response.data;
    if (data == null) {
      return const MpesaPaymentStatus(
        resultCode: '-1',
        resultDesc: 'Unable to query payment status: empty response',
      );
    }

    return MpesaPaymentStatus.fromJson(data);
  }

  @override
  bool validatePhoneNumber(String phoneNumber) {
    final cleaned = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
    final kenyaRegex = RegExp(r'^(?:254|\+254|0)?(7\d{8}|1\d{8})$');
    return kenyaRegex.hasMatch(cleaned);
  }

  @override
  String formatPhoneNumber(String phoneNumber) {
    String cleaned = phoneNumber.replaceAll(RegExp(r'[^\d]'), '');
    if (cleaned.startsWith('0')) {
      cleaned = '254${cleaned.substring(1)}';
    } else if (cleaned.length == 9) {
      cleaned = '254$cleaned';
    }
    return cleaned;
  }

  @override
  Future<bool> isMpesaAvailable() async {
    try {
      final response = await _apiClient.get<Map<String, dynamic>>(
        Endpoints.mpesaStatus,
      );
      final data = response.data?['data'];
      return data is Map<String, dynamic> && data['enabled'] == true;
    } catch (_) {
      return false;
    }
  }
}

// Made with Bob
