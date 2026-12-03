import 'package:flutter_test/flutter_test.dart';
import 'package:countypay/domain/entities/revenue_service.dart';
import 'package:countypay/domain/entities/transaction.dart';
import 'package:countypay/domain/entities/user.dart';
import 'package:countypay/domain/entities/ward.dart';

void main() {
  group('v1 transaction contract', () {
    final response = <String, dynamic>{
      'id': '43',
      'clientTransactionId': '550e8400-e29b-41d4-a716-446655440000',
      'transactionRef': 'CP-2026-000043',
      'countyId': '1',
      'officerId': '8',
      'wardId': '12',
      'serviceId': '18',
      'serviceName': 'Market Fee',
      'amountMinor': 12550,
      'currency': 'KES',
      'paymentMethod': 'cash',
      'paymentStatus': 'completed',
      'syncStatus': 'synced',
      'payerName': 'Jane Doe',
      'payerPhone': null,
      'receiptNumber': null,
      'notes': 'Counter 2',
      'recordedAt': '2026-10-28T09:00:00Z',
      'createdAt': '2026-10-28T09:00:03Z',
      'updatedAt': null,
    };

    test(
      'serializes a transaction request without client-controlled scope',
      () {
        final transaction = Transaction.fromJson(response);
        final request = transaction.toCreateRequestJson();

        expect(transaction.amountMinor, 12550);
        expect(transaction.amount, 125.5);
        expect(request['clientTransactionId'], response['clientTransactionId']);
        expect(request['amountMinor'], 12550);
        expect(request['currency'], 'KES');
        expect(request['recordedAt'], '2026-10-28T09:00:00.000Z');
        expect(
          request.keys,
          containsAll([
            'clientTransactionId',
            'serviceId',
            'amountMinor',
            'currency',
            'paymentMethod',
            'payerName',
            'payerPhone',
            'notes',
            'recordedAt',
          ]),
        );
        expect(request.keys, isNot(contains('countyId')));
        expect(request.keys, isNot(contains('officerId')));
        expect(request.keys, isNot(contains('wardId')));
        expect(request.keys, isNot(contains('paymentStatus')));
      },
    );

    test('rejects fractional minor units and non-KES currency', () {
      expect(
        () => Transaction.fromJson({...response, 'amountMinor': 12550.5}),
        throwsFormatException,
      );
      expect(
        () => Transaction.fromJson({...response, 'currency': 'USD'}),
        throwsFormatException,
      );
    });
  });

  test(
    'parses the canonical service response without floating-point money',
    () {
      final service = RevenueService.fromJson({
        'id': '18',
        'countyId': '1',
        'name': 'Market Fee',
        'description': null,
        'amountMinor': 12550,
        'currency': 'KES',
        'serviceType': 'market',
        'isActive': true,
        'createdAt': '2026-10-28T09:00:00Z',
        'updatedAt': null,
      });

      expect(service.amountMinor, 12550);
      expect(service.formattedAmount, 'KES 125.50');
      expect(service.toJson()['amountMinor'], 12550);
      expect(
        () => RevenueService.fromJson({
          'id': '18',
          'countyId': '1',
          'name': 'Invalid',
          'amountMinor': 1.5,
          'serviceType': 'market',
          'isActive': true,
        }),
        throwsFormatException,
      );
    },
  );

  test('parses canonical user and ward JSON with decimal-string IDs', () {
    final createdAt = DateTime.parse('2026-10-28T09:00:00Z');
    final user = User.fromJson({
      'id': '8',
      'email': 'officer@example.test',
      'name': 'Jane Doe',
      'role': 'admin',
      'countyId': '1',
      'countyName': null,
      'wardId': null,
      'wardName': null,
      'phoneNumber': null,
      'isActive': true,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': null,
    });
    final ward = Ward.fromJson({
      'id': '12',
      'countyId': '1',
      'name': 'Central Ward',
      'code': 'CEN',
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': null,
    });

    expect(user.id, '8');
    expect(user.role, 'admin');
    expect(ward.id, '12');
    expect(ward.countyId, '1');
  });
}
