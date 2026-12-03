const toIsoStringOrNull = (value) => {
  if (value == null) return null;
  const date = value instanceof Date ? value : new Date(value);
  return Number.isNaN(date.getTime()) ? null : date.toISOString();
};

const toApiUser = (user) => ({
  id: String(user.id),
  email: user.email,
  name: user.name,
  phoneNumber: user.phone_number ?? null,
  role: user.role,
  countyId: String(user.county_id),
  countyName: user.county_name ?? null,
  wardId: user.ward_id == null ? null : String(user.ward_id),
  wardName: user.ward_name ?? null,
  isActive: user.is_active,
  createdAt: toIsoStringOrNull(user.created_at),
  updatedAt: toIsoStringOrNull(user.updated_at),
});

const toApiWard = (ward) => ({
  id: String(ward.id),
  name: ward.name,
  code: ward.code,
  countyId: String(ward.county_id),
  createdAt: toIsoStringOrNull(ward.created_at),
  updatedAt: toIsoStringOrNull(ward.updated_at),
});

const toApiRevenueService = (service) => ({
  id: String(service.id),
  countyId: String(service.county_id),
  name: service.name,
  description: service.description ?? null,
  amountMinor: Number(service.amount_minor),
  currency: String(service.currency || 'KES').trim(),
  serviceType: service.service_type,
  isActive: service.is_active,
  createdAt: toIsoStringOrNull(service.created_at),
  updatedAt: toIsoStringOrNull(service.updated_at),
});

const toApiTransaction = (row) => ({
  id: String(row.id),
  clientTransactionId: row.client_transaction_id,
  transactionRef: row.transaction_ref,
  countyId: String(row.county_id),
  officerId: String(row.officer_id),
  wardId: String(row.ward_id),
  serviceId: String(row.service_id),
  serviceName: row.service_name,
  amountMinor: Number(row.amount_minor),
  currency: String(row.currency || 'KES').trim(),
  paymentMethod: row.payment_method,
  paymentStatus: row.payment_status,
  syncStatus: row.sync_status,
  payerName: row.payer_name || null,
  payerPhone: row.payer_phone || null,
  receiptNumber: row.mpesa_receipt_number || row.mpesa_receipt || null,
  notes: row.notes ?? null,
  recordedAt: toIsoStringOrNull(row.recorded_at),
  createdAt: toIsoStringOrNull(row.received_at),
  updatedAt: null,
});

module.exports = {
  toApiUser,
  toApiWard,
  toApiRevenueService,
  toApiTransaction,
};
