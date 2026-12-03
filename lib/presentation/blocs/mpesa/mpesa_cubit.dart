import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/repositories/mpesa_repository_interface.dart';
import 'mpesa_state.dart';

class MpesaCubit extends Cubit<MpesaState> {
  final MpesaRepositoryInterface _mpesaRepository;
  Timer? _statusCheckTimer;
  int _statusCheckAttempts = 0;
  static const int _maxStatusCheckAttempts = 30; // 30 attempts = ~60 seconds
  static const Duration _statusCheckInterval = Duration(seconds: 2);

  MpesaCubit({required MpesaRepositoryInterface mpesaRepository})
    : _mpesaRepository = mpesaRepository,
      super(const MpesaInitial());

  @override
  Future<void> close() {
    _statusCheckTimer?.cancel();
    return super.close();
  }

  /// Check if M-Pesa is available
  Future<void> checkAvailability() async {
    try {
      final isAvailable = await _mpesaRepository.isMpesaAvailable();
      if (!isAvailable) {
        emit(const MpesaUnavailable('M-Pesa service is currently unavailable'));
      } else {
        emit(const MpesaInitial());
      }
    } catch (e) {
      emit(MpesaError(e.toString()));
    }
  }

  /// Validate phone number
  Future<void> validatePhoneNumber(String phoneNumber) async {
    try {
      emit(const MpesaValidating());

      final isValid = _mpesaRepository.validatePhoneNumber(phoneNumber);
      if (!isValid) {
        emit(
          const MpesaValidationError(
            'Invalid phone number. Please enter a valid Kenyan phone number (e.g., 0712345678 or 254712345678)',
          ),
        );
        return;
      }

      final formattedNumber = _mpesaRepository.formatPhoneNumber(phoneNumber);
      emit(MpesaValidationSuccess(formattedNumber));
    } catch (e) {
      emit(MpesaValidationError(e.toString()));
    }
  }

  /// Initiate M-Pesa STK push
  Future<void> initiatePayment({
    required String phoneNumber,
    required double amount,
    required String accountReference,
    required String transactionDesc,
  }) async {
    try {
      // Validate phone number first
      final isValid = _mpesaRepository.validatePhoneNumber(phoneNumber);
      if (!isValid) {
        emit(const MpesaValidationError('Invalid phone number'));
        return;
      }

      final formattedNumber = _mpesaRepository.formatPhoneNumber(phoneNumber);

      emit(MpesaProcessing(phoneNumber: formattedNumber, amount: amount));

      final result = await _mpesaRepository.initiateSTKPush(
        phoneNumber: formattedNumber,
        amount: amount,
        accountReference: accountReference,
        transactionDesc: transactionDesc,
      );

      if (result.success && result.checkoutRequestId != null) {
        emit(
          MpesaPromptSent(
            checkoutRequestId: result.checkoutRequestId!,
            merchantRequestId: result.merchantRequestId ?? '',
            phoneNumber: formattedNumber,
            amount: amount,
            customerMessage:
                result.customerMessage ?? 'Please enter your M-Pesa PIN',
          ),
        );

        // Start checking payment status
        _startStatusCheck(result.checkoutRequestId!);
      } else {
        emit(
          MpesaPaymentFailed(
            message: result.responseDescription ?? 'Failed to initiate payment',
            resultCode: result.responseCode,
          ),
        );
      }
    } catch (e) {
      emit(MpesaError(e.toString()));
    }
  }

  /// Start periodic status check
  void _startStatusCheck(String checkoutRequestId) {
    _statusCheckAttempts = 0;
    _statusCheckTimer?.cancel();

    _statusCheckTimer = Timer.periodic(_statusCheckInterval, (timer) async {
      _statusCheckAttempts++;

      if (_statusCheckAttempts > _maxStatusCheckAttempts) {
        timer.cancel();
        emit(
          const MpesaPaymentFailed(
            message: 'Payment timeout. Please try again.',
            resultCode: 'TIMEOUT',
          ),
        );
        return;
      }

      await _checkPaymentStatus(checkoutRequestId);
    });
  }

  /// Check payment status
  Future<void> _checkPaymentStatus(String checkoutRequestId) async {
    try {
      final status = await _mpesaRepository.queryPaymentStatus(
        checkoutRequestId,
      );

      if (status.isSuccess) {
        _statusCheckTimer?.cancel();
        emit(
          MpesaPaymentSuccess(
            paymentStatus: status,
            completedAt: DateTime.now(),
          ),
        );
      } else if (status.isCancelled) {
        _statusCheckTimer?.cancel();
        emit(MpesaPaymentCancelled(status.resultDesc));
      } else if (status.isFailed && !status.isPending) {
        _statusCheckTimer?.cancel();
        emit(
          MpesaPaymentFailed(
            message: status.resultDesc,
            resultCode: status.resultCode,
          ),
        );
      } else if (status.isPending) {
        // Keep checking
        emit(
          MpesaPaymentPending(
            checkoutRequestId: checkoutRequestId,
            message: 'Waiting for payment confirmation...',
          ),
        );
      }
    } catch (e) {
      // Don't emit error during status check, just continue checking
      // Only emit error if it's a critical failure
      if (_statusCheckAttempts > 5) {
        _statusCheckTimer?.cancel();
        emit(MpesaError('Failed to check payment status: ${e.toString()}'));
      }
    }
  }

  /// Manually check payment status
  Future<void> checkPaymentStatus(String checkoutRequestId) async {
    try {
      emit(MpesaCheckingStatus(checkoutRequestId));

      final status = await _mpesaRepository.queryPaymentStatus(
        checkoutRequestId,
      );

      if (status.isSuccess) {
        emit(
          MpesaPaymentSuccess(
            paymentStatus: status,
            completedAt: DateTime.now(),
          ),
        );
      } else if (status.isCancelled) {
        emit(MpesaPaymentCancelled(status.resultDesc));
      } else if (status.isPending) {
        emit(
          MpesaPaymentPending(
            checkoutRequestId: checkoutRequestId,
            message: status.resultDesc,
          ),
        );
      } else {
        emit(
          MpesaPaymentFailed(
            message: status.resultDesc,
            resultCode: status.resultCode,
          ),
        );
      }
    } catch (e) {
      emit(MpesaError(e.toString()));
    }
  }

  /// Cancel payment (stop checking status)
  void cancelPayment() {
    _statusCheckTimer?.cancel();
    emit(const MpesaPaymentCancelled('Payment cancelled by user'));
  }

  /// Reset to initial state
  void reset() {
    _statusCheckTimer?.cancel();
    _statusCheckAttempts = 0;
    emit(const MpesaInitial());
  }

  /// Format phone number for display
  String formatPhoneNumber(String phoneNumber) {
    return _mpesaRepository.formatPhoneNumber(phoneNumber);
  }

  /// Validate phone number without emitting state
  bool isValidPhoneNumber(String phoneNumber) {
    return _mpesaRepository.validatePhoneNumber(phoneNumber);
  }
}

// Made with Bob
