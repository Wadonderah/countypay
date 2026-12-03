/**
 * Sync Controller
 * 
 * Handles offline sync operations for batch transaction uploads
 */

const TransactionModel = require('../models/Transaction');
const RevenueServiceModel = require('../models/RevenueService');
const { ApiError, asyncHandler } = require('../middleware/errorHandler');
const logger = require('../config/logger');

/**
 * Batch upload offline transactions
 * POST /api/sync/batch
 */
const batchUpload = asyncHandler(async (req, res) => {
  const { transactions } = req.body;
  const countyId = req.countyId;
  const officerId = req.user.userId;

  if (req.user.role !== 'officer') {
    throw new ApiError(403, 'Only officers may upload collected transactions');
  }
  if (!req.user.wardId) {
    throw new ApiError(400, 'Officer must be assigned to a ward');
  }

  if (!Array.isArray(transactions) || transactions.length === 0) {
    throw new ApiError(400, 'Transactions array is required and must not be empty');
  }

  if (transactions.length > 100) {
    throw new ApiError(400, 'Maximum 100 transactions per batch');
  }

  const uuidPattern = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
  if (transactions.some((txn) => !uuidPattern.test(txn?.clientTransactionId || ''))) {
    throw new ApiError(400, 'Every transaction must include a valid clientTransactionId UUID');
  }

  const results = [];

  for (const txn of transactions) {
    try {
      const clientTransactionId = txn.clientTransactionId;
      const serviceIdValue = String(txn.serviceId ?? '');
      const serviceId = /^[1-9][0-9]*$/.test(serviceIdValue)
        && Number.isSafeInteger(Number(serviceIdValue))
        ? Number(serviceIdValue)
        : null;
      const validOptionalText = (value, maxLength) => value == null
        || (typeof value === 'string' && value.length <= maxLength);
      const validRecordedAt = txn.recordedAt == null
        || (typeof txn.recordedAt === 'string'
          && /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d+)?(?:Z|[+-]\d{2}:\d{2})$/.test(txn.recordedAt)
          && Number.isFinite(Date.parse(txn.recordedAt)));

      if (!serviceId
          || !Number.isSafeInteger(txn.amountMinor)
          || txn.amountMinor <= 0
          || txn.currency !== 'KES'
          || !['cash', 'mpesa'].includes(txn.paymentMethod)
          || !validOptionalText(txn.payerName, 255)
          || !validOptionalText(txn.payerPhone, 20)
          || !validOptionalText(txn.notes, 500)
          || !validRecordedAt) {
        results.push({
          clientTransactionId,
          syncStatus: 'failed',
          errorCode: 'invalid_transaction',
          message: 'Transaction fields do not match the sync contract.',
        });
        continue;
      }

      const existing = await TransactionModel.getTransactionByClientTransactionId(
        clientTransactionId,
        countyId
      );
      if (existing) {
        const sameRequest = TransactionModel.matchesCreateRequest(existing, {
          countyId,
          wardId: req.user.wardId,
          officerId,
          serviceId,
          amountMinor: txn.amountMinor,
          currency: txn.currency,
          paymentMethod: txn.paymentMethod,
          payerName: txn.payerName,
          payerPhone: txn.payerPhone,
          notes: txn.notes,
          recordedAt: txn.recordedAt,
        });
        if (!sameRequest) {
          results.push({
            clientTransactionId,
            syncStatus: 'failed',
            errorCode: 'idempotency_conflict',
            message: 'This clientTransactionId already belongs to a different transaction.',
          });
          continue;
        }
        results.push({
          clientTransactionId,
          transactionId: String(existing.id),
          syncStatus: 'synced',
        });
        continue;
      }

      const service = await RevenueServiceModel.getServiceById(serviceId, countyId);
      if (!service || !service.is_active) {
        results.push({
          clientTransactionId,
          syncStatus: 'failed',
          errorCode: 'service_unavailable',
          message: 'The selected service is unavailable in this county.',
        });
        continue;
      }

      if (Number(service.amount_minor) !== txn.amountMinor) {
        results.push({
          clientTransactionId,
          syncStatus: 'failed',
          errorCode: 'service_price_changed',
          message: 'The service tariff changed; refresh services before retrying.',
        });
        continue;
      }

      const transaction = await TransactionModel.createTransaction({
        countyId,
        wardId: req.user.wardId,
        officerId,
        serviceId,
        transactionRef: TransactionModel.generateTransactionRef(countyId),
        clientTransactionId,
        amountMinor: txn.amountMinor,
        currency: txn.currency,
        paymentMethod: txn.paymentMethod,
        paymentStatus: txn.paymentMethod === 'cash' ? 'completed' : 'pending',
        syncStatus: 'synced',
        payerName: txn.payerName,
        payerPhone: txn.payerPhone,
        notes: txn.notes,
        recordedAt: txn.recordedAt,
      });

      if (transaction.idempotencyConflict) {
        results.push({
          clientTransactionId,
          syncStatus: 'failed',
          errorCode: 'idempotency_conflict',
          message: 'This clientTransactionId already belongs to a different transaction.',
        });
        continue;
      }

      results.push({
        clientTransactionId,
        transactionId: String(transaction.id),
        syncStatus: 'synced',
      });

      logger.info(`Synced transaction ${transaction.transaction_ref} for officer ${officerId}`);
    } catch (error) {
      logger.error('Failed to process sync transaction', {
        clientTransactionId: txn?.clientTransactionId,
        code: error.code,
      });
      results.push({
        clientTransactionId: txn?.clientTransactionId,
        syncStatus: 'failed',
        errorCode: 'processing_error',
        message: 'Transaction could not be synchronized. Retry with the same clientTransactionId.',
      });
    }
  }

  const syncedCount = results.filter((result) => result.syncStatus === 'synced').length;
  if (syncedCount > 0) {
    const io = req.app.get('io');
    if (io) {
      io.to(`user_${officerId}`).emit('sync:completed', {
        count: syncedCount,
        officerId,
      });
    }
  }

  res.json({
    success: true,
    data: { results },
  });
});

module.exports = { batchUpload };
