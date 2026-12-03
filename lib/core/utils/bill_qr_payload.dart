/// A bill encoded by a CountyPay-compatible QR code.
///
/// Version 1 payloads use this URI shape:
/// `countypay://bill?v=1&service=Parking%20fee&amountMinor=5000&account=ABC-123`
/// The scanned values only prefill the collection form; they never authorize
/// or confirm a payment.
class BillQrPayload {
  const BillQrPayload({
    required this.service,
    required this.amountMinor,
    this.accountReference,
  });

  final String service;
  final int amountMinor;
  final String? accountReference;

  static BillQrPayload parse(String rawValue) {
    final uri = Uri.tryParse(rawValue.trim());
    if (uri == null || uri.scheme != 'countypay' || uri.host != 'bill') {
      throw const FormatException('This is not a CountyPay bill QR code.');
    }

    if (uri.queryParameters['v'] != '1') {
      throw const FormatException('This bill QR version is not supported.');
    }

    final service = uri.queryParameters['service']?.trim() ?? '';
    final amountMinor = int.tryParse(uri.queryParameters['amountMinor'] ?? '');
    if (service.isEmpty ||
        service.length > 80 ||
        amountMinor == null ||
        amountMinor <= 0 ||
        amountMinor > 9007199254740991) {
      throw const FormatException('The bill QR is missing valid bill details.');
    }

    final accountReference = uri.queryParameters['account']?.trim();
    if (accountReference != null &&
        (accountReference.isEmpty || accountReference.length > 64)) {
      throw const FormatException('The account reference is invalid.');
    }

    return BillQrPayload(
      service: service,
      amountMinor: amountMinor,
      accountReference: accountReference,
    );
  }
}
