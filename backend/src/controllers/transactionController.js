/**
 * Transaction Controller
 * 
 * Handles transaction-related operations with county isolation
 */

const TransactionModel = require('../models/Transaction');
const RevenueServiceModel = require('../models/RevenueService');
const { ApiError, asyncHandler } = require('../middleware/errorHandler');
const logger = require('../config/logger');
const { toApiTransaction } = require('../utils/apiSerializers');

const parseServerId = (value, fieldName) => {
  if (value === undefined) return undefined;
  if (!/^[1-9][0-9]*$/.test(String(value))) {
    throw new ApiError(400, `${fieldName} must be a positive server ID`);
  }
  const parsed = Number(value);
  if (!Number.isSafeInteger(parsed)) {
    throw new ApiError(400, `${fieldName} is outside the supported ID range`);
  }
  return parsed;
};

const isValidDateFilter = (value) => {
  if (/^\d{4}-\d{2}-\d{2}$/.test(value)) {
    const date = new Date(`${value}T00:00:00.000Z`);
    return !Number.isNaN(date.getTime()) && date.toISOString().slice(0, 10) === value;
  }
  return /(?:Z|[+-]\d{2}:\d{2})$/.test(value)
    && Number.isFinite(Date.parse(value));
};

const isValidTimestamp = (value) => typeof value === 'string'
  && /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d+)?(?:Z|[+-]\d{2}:\d{2})$/.test(value)
  && Number.isFinite(Date.parse(value));

/**
 * Get all transactions for county with filters
 * GET /api/transactions
 */
const getTransactions = asyncHandler(async (req, res) => {
  const countyId = req.countyId;
  const {
    wardId,
    serviceId,
    paymentStatus,
    paymentMethod,
    startDate,
    endDate,
  } = req.query;
  const page = Number(req.query.page || '1');
  const limit = Number(req.query.limit || '20');
  if (!Number.isInteger(page) || page < 1) {
    throw new ApiError(400, 'page must be a positive integer');
  }
  if (!Number.isInteger(limit) || limit < 1 || limit > 100) {
    throw new ApiError(400, 'limit must be between 1 and 100');
  }
  if (paymentStatus && !['pending', 'completed', 'failed', 'cancelled', 'disputed', 'reversed', 'refunded'].includes(paymentStatus)) {
    throw new ApiError(400, 'paymentStatus is invalid');
  }
  if (paymentMethod && !['cash', 'mpesa', 'card', 'bank_transfer'].includes(paymentMethod)) {
    throw new ApiError(400, 'paymentMethod is invalid');
  }
  if (startDate && !isValidDateFilter(startDate)) {
    throw new ApiError(400, 'startDate must be an ISO date or RFC 3339 timestamp');
  }
  if (endDate && !isValidDateFilter(endDate)) {
    throw new ApiError(400, 'endDate must be an ISO date or RFC 3339 timestamp');
  }
  if (startDate && endDate && Date.parse(startDate) >= Date.parse(endDate)) {
    throw new ApiError(400, 'endDate must be later than startDate');
  }

  // Build filters
  const filters = {
    ward_id: parseServerId(wardId, 'wardId'),
    service_id: parseServerId(serviceId, 'serviceId'),
    payment_status: paymentStatus,
    payment_method: paymentMethod,
    date_from: startDate,
    date_to: endDate,
    limit,
    offset: (page - 1) * limit,
  };

  // Officers can only see their own transactions
  if (req.user.role === 'officer') {
    filters.officer_id = req.user.userId;
  } else if (req.user.role === 'supervisor') {
    if (!req.user.wardId) throw new ApiError(403, 'Supervisor must be assigned to a ward');
    if (wardId && String(parseServerId(wardId, 'wardId')) !== String(req.user.wardId)) {
      throw new ApiError(403, 'Access denied');
    }
    filters.ward_id = req.user.wardId;
  }

  // Get transactions and count
  const [transactions, totalCount] = await Promise.all([
    TransactionModel.getTransactionsByCounty(countyId, filters),
    TransactionModel.getTransactionCount(countyId, filters),
  ]);

  res.json({
    success: true,
    data: {
      transactions: transactions.map(toApiTransaction),
    },
    meta: {
      page,
      limit,
      total: totalCount,
      pages: Math.ceil(totalCount / limit),
    },
  });
});

/**
 * Get transaction by ID
 * GET /api/transactions/:id
 */
const getTransactionById = asyncHandler(async (req, res) => {
  const id = parseServerId(req.params.id, 'transactionId');
  const countyId = req.countyId;

  const transaction = await TransactionModel.getTransactionById(id, countyId);

  if (!transaction) {
    throw new ApiError(404, 'Transaction not found');
  }

  // Officers can only view their own transactions
  if (req.user.role === 'officer' && transaction.officer_id !== req.user.userId) {
    throw new ApiError(403, 'Access denied');
  }
  if (req.user.role === 'supervisor'
      && (!req.user.wardId || String(transaction.ward_id) !== String(req.user.wardId))) {
    throw new ApiError(404, 'Transaction not found');
  }

  res.json({
    success: true,
    data: { transaction: toApiTransaction(transaction) },
  });
});

/**
 * Create new transaction
 * POST /api/transactions
 */
const createTransaction = asyncHandler(async (req, res) => {
  const {
    clientTransactionId,
    serviceId,
    amountMinor,
    currency,
    paymentMethod,
    payerName,
    payerPhone,
    notes,
    recordedAt,
  } = req.body;

  if (req.user.role !== 'officer') {
    throw new ApiError(403, 'Only officers may record transactions');
  }
  if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(clientTransactionId || '')) {
    throw new ApiError(400, 'clientTransactionId must be a UUID');
  }
  if (!Number.isSafeInteger(amountMinor) || amountMinor <= 0) {
    throw new ApiError(400, 'amountMinor must be a positive safe integer');
  }
  if (currency !== 'KES') {
    throw new ApiError(400, 'currency must be KES');
  }
  if (!['cash', 'mpesa'].includes(paymentMethod)) {
    throw new ApiError(400, 'paymentMethod must be cash or mpesa');
  }
  if (payerName != null && (typeof payerName !== 'string' || payerName.length > 255)) {
    throw new ApiError(400, 'payerName must be a string of at most 255 characters');
  }
  if (payerPhone != null && (typeof payerPhone !== 'string' || payerPhone.length > 20)) {
    throw new ApiError(400, 'payerPhone must be a string of at most 20 characters');
  }
  if (notes != null && (typeof notes !== 'string' || notes.length > 500)) {
    throw new ApiError(400, 'notes must be a string of at most 500 characters');
  }
  if (recordedAt != null && !isValidTimestamp(recordedAt)) {
    throw new ApiError(400, 'recordedAt must be an RFC 3339 timestamp');
  }

  const countyId = req.countyId;
  const officerId = req.user.userId;
  const wardId = req.user.wardId;
  const serverServiceId = parseServerId(serviceId, 'serviceId');

  // Officers must have a ward assigned
  if (req.user.role === 'officer' && !wardId) {
    throw new ApiError(400, 'Officer must be assigned to a ward');
  }

  // An accepted request stays replayable if its tariff is later changed or
  // the service is deactivated. Compare the immutable request before applying
  // today's catalog rules; mismatched key reuse is always rejected.
  const existing = await TransactionModel.getTransactionByClientTransactionId(
    clientTransactionId,
    countyId
  );
  if (existing) {
    const sameRequest = TransactionModel.matchesCreateRequest(existing, {
      countyId,
      officerId,
      wardId,
      serviceId: serverServiceId,
      amountMinor,
      currency,
      paymentMethod,
      payerName,
      payerPhone,
      notes,
      recordedAt,
    });
    if (!sameRequest) {
      throw new ApiError(409, 'clientTransactionId was already used for a different transaction');
    }
    return res.status(200).json({
      success: true,
      data: { transaction: toApiTransaction(existing), replayed: true },
    });
  }

  const service = await RevenueServiceModel.getServiceById(serverServiceId, countyId);
  if (!service || !service.is_active) {
    throw new ApiError(404, 'Active service not found in this county');
  }
  if (Number(service.amount_minor) !== amountMinor) {
    throw new ApiError(400, 'amountMinor must match the active service tariff');
  }

  // Generate transaction reference
  const transactionRef = TransactionModel.generateTransactionRef(countyId);

  // Cash collection is recorded by the officer; M-Pesa remains pending until
  // the backend verifies the provider callback or status query.
  const paymentStatus = paymentMethod === 'cash' ? 'completed' : 'pending';

  // Create transaction
  const transaction = await TransactionModel.createTransaction({
    countyId,
    wardId,
    officerId,
    serviceId: serverServiceId,
    transactionRef,
    clientTransactionId,
    amountMinor,
    currency,
    paymentMethod,
    paymentStatus,
    syncStatus: 'synced',
    payerName,
    payerPhone,
    notes,
    recordedAt,
  });

  if (transaction.idempotencyConflict) {
    throw new ApiError(409, 'clientTransactionId was already used for a different transaction');
  }

  // Emit real-time update via Socket.io
  const io = req.app.get('io');
  if (io) {
    const event = {
      transactionId: String(transaction.id),
      transactionRef: transaction.transaction_ref,
      wardId: String(transaction.ward_id),
      amountMinor: Number(transaction.amount_minor),
      currency: String(transaction.currency || 'KES').trim(),
      paymentStatus: transaction.payment_status,
    };
    io.to(`user_${officerId}`).emit('transaction:created', {
      transaction: toApiTransaction(transaction),
    });
    io.to(`ward_${countyId}_${wardId}`).emit('transaction:created', event);
    io.to(`county_${countyId}_cfo`).emit('transaction:created', event);
    io.to(`county_${countyId}_admin`).emit('transaction:created', event);
  }

  logger.info('Transaction created', { transactionId: transaction.id, officerId });

  res.status(transaction.replayed ? 200 : 201).json({
    success: true,
    data: transaction.replayed
      ? { transaction: toApiTransaction(transaction), replayed: true }
      : { transaction: toApiTransaction(transaction) },
  });
});

module.exports = { getTransactions, getTransactionById, createTransaction };
