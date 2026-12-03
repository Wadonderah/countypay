const test = require('node:test');
const assert = require('node:assert/strict');

const {
  toApiUser,
  toApiWard,
  toApiRevenueService,
  toApiTransaction,
} = require('../src/utils/apiSerializers');

const assertKeys = (actual, expected) => {
  assert.deepEqual(Object.keys(actual).sort(), [...expected].sort());
};

test('API serializers emit the documented camelCase user, ward, and service fields', () => {
  const now = new Date('2026-10-28T09:00:00.000Z');
  const user = toApiUser({
    id: 8,
    county_id: 1,
    county_name: 'Test County',
    ward_id: 12,
    ward_name: 'Central Ward',
    email: 'officer@example.test',
    name: 'Jane Doe',
    phone_number: null,
    role: 'officer',
    is_active: true,
    created_at: now,
    updated_at: null,
  });
  const ward = toApiWard({
    id: 12,
    county_id: 1,
    name: 'Central Ward',
    code: 'CEN',
    created_at: now,
    updated_at: null,
  });
  const service = toApiRevenueService({
    id: 18,
    county_id: 1,
    name: 'Market Fee',
    description: null,
    amount_minor: '12550',
    currency: 'KES  ',
    service_type: 'market',
    is_active: true,
    created_at: now,
    updated_at: null,
  });

  assertKeys(user, [
    'id', 'email', 'name', 'phoneNumber', 'role', 'countyId', 'countyName',
    'wardId', 'wardName', 'isActive', 'createdAt', 'updatedAt',
  ]);
  assertKeys(ward, ['id', 'name', 'code', 'countyId', 'createdAt', 'updatedAt']);
  assertKeys(service, [
    'id', 'countyId', 'name', 'description', 'amountMinor', 'currency',
    'serviceType', 'isActive', 'createdAt', 'updatedAt',
  ]);
  assert.equal(user.countyId, '1');
  assert.equal(user.wardId, '12');
  assert.equal(user.createdAt, now.toISOString());
  assert.equal(service.amountMinor, 12550);
  assert.equal(service.currency, 'KES');
});

test('transaction serializer matches v1 response fields and keeps money and timestamps canonical', () => {
  const now = new Date('2026-10-28T09:00:00.000Z');
  const transaction = toApiTransaction({
    id: 43,
    client_transaction_id: '550e8400-e29b-41d4-a716-446655440000',
    transaction_ref: 'CP-2026-000043',
    county_id: 1,
    officer_id: 8,
    ward_id: 12,
    service_id: 18,
    service_name: 'Market Fee',
    amount_minor: '12550',
    currency: 'KES',
    payment_method: 'cash',
    payment_status: 'completed',
    sync_status: 'synced',
    payer_name: 'Jane Doe',
    payer_phone: null,
    mpesa_receipt_number: null,
    notes: 'Counter 2',
    recorded_at: now,
    received_at: now,
  });

  assertKeys(transaction, [
    'id', 'clientTransactionId', 'transactionRef', 'countyId', 'officerId',
    'wardId', 'serviceId', 'serviceName', 'amountMinor', 'currency',
    'paymentMethod', 'paymentStatus', 'syncStatus', 'payerName', 'payerPhone',
    'receiptNumber', 'notes', 'recordedAt', 'createdAt', 'updatedAt',
  ]);
  assert.equal(transaction.id, '43');
  assert.equal(transaction.amountMinor, 12550);
  assert.equal(transaction.paymentStatus, 'completed');
  assert.equal(transaction.syncStatus, 'synced');
  assert.equal(transaction.recordedAt, now.toISOString());
  assert.equal(transaction.notes, 'Counter 2');
});
