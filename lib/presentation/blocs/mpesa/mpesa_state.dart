import 'package:equatable/equatable.dart';
import '../../../domain/repositories/mpesa_repository_interface.dart';

abstract class MpesaState extends Equatable {
  const MpesaState();

  @override
  List<Object?> get props => [];
}

class MpesaInitial extends MpesaState {
  const MpesaInitial();
}

class MpesaValidating extends MpesaState {
  const MpesaValidating();
}

class MpesaValidationSuccess extends MpesaState {
  final String formattedPhoneNumber;

  const MpesaValidationSuccess(this.formattedPhoneNumber);

  @override
  List<Object?> get props => [formattedPhoneNumber];
}

class MpesaValidationError extends MpesaState {
  final String message;

  const MpesaValidationError(this.message);

  @override
  List<Object?> get props => [message];
}

class MpesaProcessing extends MpesaState {
  final String phoneNumber;
  final double amount;

  const MpesaProcessing({required this.phoneNumber, required this.amount});

  @override
  List<Object?> get props => [phoneNumber, amount];
}

class MpesaPromptSent extends MpesaState {
  final String checkoutRequestId;
  final String merchantRequestId;
  final String phoneNumber;
  final double amount;
  final String customerMessage;

  const MpesaPromptSent({
    required this.checkoutRequestId,
    required this.merchantRequestId,
    required this.phoneNumber,
    required this.amount,
    required this.customerMessage,
  });

  @override
  List<Object?> get props => [
    checkoutRequestId,
    merchantRequestId,
    phoneNumber,
    amount,
    customerMessage,
  ];
}

class MpesaCheckingStatus extends MpesaState {
  final String checkoutRequestId;

  const MpesaCheckingStatus(this.checkoutRequestId);

  @override
  List<Object?> get props => [checkoutRequestId];
}

class MpesaPaymentSuccess extends MpesaState {
  final MpesaPaymentStatus paymentStatus;
  final DateTime completedAt;

  const MpesaPaymentSuccess({
    required this.paymentStatus,
    required this.completedAt,
  });

  @override
  List<Object?> get props => [paymentStatus, completedAt];
}

class MpesaPaymentPending extends MpesaState {
  final String checkoutRequestId;
  final String message;

  const MpesaPaymentPending({
    required this.checkoutRequestId,
    required this.message,
  });

  @override
  List<Object?> get props => [checkoutRequestId, message];
}

class MpesaPaymentCancelled extends MpesaState {
  final String message;

  const MpesaPaymentCancelled(this.message);

  @override
  List<Object?> get props => [message];
}

class MpesaPaymentFailed extends MpesaState {
  final String message;
  final String? resultCode;

  const MpesaPaymentFailed({required this.message, this.resultCode});

  @override
  List<Object?> get props => [message, resultCode];
}

class MpesaError extends MpesaState {
  final String message;

  const MpesaError(this.message);

  @override
  List<Object?> get props => [message];
}

class MpesaUnavailable extends MpesaState {
  final String message;

  const MpesaUnavailable(this.message);

  @override
  List<Object?> get props => [message];
}

// Made with Bob
