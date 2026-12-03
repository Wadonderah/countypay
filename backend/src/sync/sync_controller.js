const Transaction = require('../models/Transaction');
const SyncQueue = require('../models/SyncQueue');
const RevenueService = require('../models/RevenueService');
const Ward = require('../models/Ward');
const logger = require('../config/logger');
const { getIO } = require('../config/socket');
const { generateTransactionRef } = require('../utils/helpers');

/**
 * Sync Controller
 * Handles offline transaction synchronization with conflict resolution
 */

/**
 * Process batch of offline transactions
 * @param {Object} params - Batch parameters
 * @param {Array} params.transactions - Array of transactions to sync
 * @param {Object} params.user - Authenticated user
 * @param {Object} params.device_info - Device information
 * @returns {Object} Sync results
 */
async function processBatch({ transactions, user, device_info }) {
  const results = [];
  let synced_count = 0;
  let failed_count = 0;
  const county_id = user.county_id;

  logger.info('Processing sync batch', {
    user_id: user.id,
    county_id,
    batch_size: transactions.length,
    device_id: device_info?.device_id
  });

  // Emit sync started event
  emitSyncStatus(county_id, {
    status: 'syncing',
    total_count: transactions.length,
    synced_count: 0,
    failed_count: 0
  });

  // Process transactions with limited concurrency
  const CONCURRENT_LIMIT = 5;
  for (let i = 0; i < transactions.length; i += CONCURRENT_LIMIT) {
    const batch = transactions.slice(i, i + CONCURRENT_LIMIT);
    const batchResults = await Promise.all(
      batch.map(txn => processTransaction(txn, user, device_info))
    );

    results.push(...batchResults);

    // Update counts
    synced_count = results.filter(r => r.status === 'synced').length;
    failed_count = results.filter(r => r.status === 'failed').length;

    // Emit progress update
    emitSyncStatus(county_id, {
      status: 'syncing',
      total_count: transactions.length,
      synced_count,
      failed_count
    });
  }

  logger.info('Sync batch completed', {
    user_id: user.id,
    county_id,
    synced_count,
    failed_count
  });

  // Emit sync completed event
  emitSyncStatus(county_id, {
    status: 'completed',
    total_count: transactions.length,
    synced_count,
    failed_count
  });

  return {
    success: true,
    synced_count,
    failed_count,
    results
  };
}

/**
 * Process single transaction
 * @param {Object} transaction - Transaction data
 * @param {Object} user - User object
 * @param {Object} device_info - Device information
 * @returns {Object} Processing result
 */
async function processTransaction(transaction, user, device_info) {
  const local_id = transaction.local_id;
  const county_id = user.county_id;

  try {
    // Validate required fields
    const validation = validateTransaction(transaction);
    if (!validation.valid) {
      return {
        local_id,
        status: 'failed',
        error: validation.error,
        error_code: 'VALIDATION_ERROR'
      };
    }

    // Check county isolation for service
    const service = await RevenueService.findById(transaction.service_id);
    if (!service) {
      return {
        local_id,
        status: 'failed',
        error: 'Service not found',
        error_code: 'SERVICE_NOT_FOUND'
      };
    }

    if (service.county_id !== county_id) {
      logger.warn('County isolation violation in sync', {
        user_county: county_id,
        service_county: service.county_id,
        user_id: user.id
      });

      return {
        local_id,
        status: 'failed',
        error: 'Service not found in your county',
        error_code: 'COUNTY_MISMATCH'
      };
    }

    // Check county isolation for ward
    const ward = await Ward.findById(transaction.ward_id);
    if (!ward) {
      return {
        local_id,
        status: 'failed',
        error: 'Ward not found',
        error_code: 'WARD_NOT_FOUND'
      };
    }

    if (ward.county_id !== county_id) {
      logger.warn('Ward county mismatch in sync', {
        user_county: county_id,
        ward_county: ward.county_id,
        user_id: user.id
      });

      return {
        local_id,
        status: 'failed',
        error: 'Ward not found in your county',
        error_code: 'COUNTY_MISMATCH'
      };
    }

    // Check for duplicate transaction reference
    let transaction_ref = transaction.transaction_ref;
    const existingTxn = await Transaction.findByRef(transaction_ref);
    
    if (existingTxn) {
      // Auto-resolve: Generate new reference
      transaction_ref = generateTransactionRef();
      logger.info('Duplicate ref resolved', {
        old_ref: transaction.transaction_ref,
        new_ref: transaction_ref,
        local_id
      });
    }

    // Validate amount against service fee (within 10% tolerance)
    const amountDiff = Math.abs(transaction.amount - service.amount);
    const tolerance = service.amount * 0.1;
    
    if (amountDiff > tolerance) {
      logger.warn('Amount mismatch in sync', {
        expected: service.amount,
        actual: transaction.amount,
        local_id
      });

      return {
        local_id,
        status: 'failed',
        error: `Amount mismatch. Expected ${service.amount}, got ${transaction.amount}`,
        error_code: 'INVALID_AMOUNT'
      };
    }

    // Check timestamp (not future, not older than 30 days)
    const created_at = new Date(transaction.created_at);
    const now = new Date();
    const thirtyDaysAgo = new Date(now.getTime() - 30 * 24 * 60 * 60 * 1000);

    if (created_at > now) {
      return {
        local_id,
        status: 'failed',
        error: 'Transaction date cannot be in the future',
        error_code: 'INVALID_TIMESTAMP'
      };
    }

    if (created_at < thirtyDaysAgo) {
      logger.warn('Old transaction synced', {
        created_at,
        local_id
      });
    }

    // Create transaction in database
    const newTransaction = await Transaction.create({
      county_id,
      transaction_ref,
      officer_id: user.id,
      ward_id: transaction.ward_id,
      service_id: transaction.service_id,
      amount: transaction.amount,
      payment_method: transaction.payment_method,
      status: transaction.status || 'completed',
      payer_name: transaction.payer_name,
      payer_phone: transaction.payer_phone,
      notes: transaction.notes,
      receipt_number: transaction.receipt_number,
      created_at: created_at,
      synced_from_device: device_info?.device_id,
      is_offline_sync: true
    });

    // Create sync queue entry
    await SyncQueue.create({
      county_id,
      transaction_id: newTransaction.id,
      local_transaction_id: local_id,
      device_id: device_info?.device_id,
      status: 'synced',
      synced_at: new Date()
    });

    logger.info('Transaction synced successfully', {
      local_id,
      server_id: newTransaction.id,
      transaction_ref,
      amount: transaction.amount
    });

    // Emit real-time event
    emitTransactionCreated(county_id, {
      transaction_id: newTransaction.id,
      transaction_ref,
      officer_name: user.name,
      ward_name: ward.name,
      service_name: service.name,
      amount: transaction.amount,
      payment_method: transaction.payment_method,
      status: newTransaction.status
    });

    return {
      local_id,
      status: 'synced',
      server_id: newTransaction.id,
      transaction_ref
    };
  } catch (error) {
    logger.error('Transaction sync failed', {
      error: error.message,
      stack: error.stack,
      local_id,
      user_id: user.id
    });

    // Create failed sync queue entry
    try {
      await SyncQueue.create({
        county_id,
        local_transaction_id: local_id,
        device_id: device_info?.device_id,
        status: 'failed',
        error_message: error.message,
        retry_count: 0
      });
    } catch (queueError) {
      logger.error('Failed to create sync queue entry', {
        error: queueError.message,
        local_id
      });
    }

    return {
      local_id,
      status: 'failed',
      error: error.message,
      error_code: 'DATABASE_ERROR'
    };
  }
}

/**
 * Validate transaction data
 * @param {Object} transaction - Transaction to validate
 * @returns {Object} Validation result
 */
function validateTransaction(transaction) {
  // Required fields
  if (!transaction.local_id) {
    return { valid: false, error: 'local_id is required' };
  }

  if (!transaction.service_id) {
    return { valid: false, error: 'service_id is required' };
  }

  if (!transaction.ward_id) {
    return { valid: false, error: 'ward_id is required' };
  }

  if (!transaction.amount || transaction.amount <= 0) {
    return { valid: false, error: 'amount must be positive' };
  }

  if (!transaction.payment_method) {
    return { valid: false, error: 'payment_method is required' };
  }

  const validPaymentMethods = ['cash', 'mpesa', 'card', 'bank_transfer'];
  if (!validPaymentMethods.includes(transaction.payment_method)) {
    return { valid: false, error: 'invalid payment_method' };
  }

  if (!transaction.created_at) {
    return { valid: false, error: 'created_at is required' };
  }

  // Optional field validation
  if (transaction.payer_name && transaction.payer_name.length > 100) {
    return { valid: false, error: 'payer_name too long (max 100 chars)' };
  }

  if (transaction.notes && transaction.notes.length > 500) {
    return { valid: false, error: 'notes too long (max 500 chars)' };
  }

  return { valid: true };
}

/**
 * Emit sync status update
 * @param {number} countyId - County ID
 * @param {Object} data - Status data
 */
function emitSyncStatus(countyId, data) {
  try {
    const io = getIO();
    if (io) {
      io.to(`county_${countyId}`).emit('sync_status', {
        ...data,
        timestamp: new Date()
      });
    }
  } catch (error) {
    logger.error('Failed to emit sync status', {
      error: error.message,
      county_id: countyId
    });
  }
}

/**
 * Emit transaction created event
 * @param {number} countyId - County ID
 * @param {Object} data - Transaction data
 */
function emitTransactionCreated(countyId, data) {
  try {
    const io = getIO();
    if (io) {
      io.to(`county_${countyId}`).emit('transaction_created', {
        ...data,
        timestamp: new Date()
      });
    }
  } catch (error) {
    logger.error('Failed to emit transaction created', {
      error: error.message,
      county_id: countyId
    });
  }
}

/**
 * Retry failed sync item
 * @param {string} syncQueueId - Sync queue ID
 * @param {Object} user - User object
 * @returns {Object} Retry result
 */
async function retrySyncItem(syncQueueId, user) {
  try {
    const syncItem = await SyncQueue.findById(syncQueueId);

    if (!syncItem) {
      throw new Error('Sync item not found');
    }

    // County isolation check
    if (syncItem.county_id !== user.county_id) {
      throw new Error('Access denied');
    }

    if (syncItem.status === 'synced') {
      return {
        success: true,
        message: 'Already synced',
        status: 'synced',
        server_id: syncItem.transaction_id
      };
    }

    // Check retry limit
    if (syncItem.retry_count >= 3) {
      throw new Error('Max retries exceeded. Manual intervention required.');
    }

    // Get original transaction data (would need to be stored)
    // For now, return error
    throw new Error('Retry not implemented. Please re-sync from device.');
  } catch (error) {
    logger.error('Sync retry failed', {
      error: error.message,
      sync_queue_id: syncQueueId,
      user_id: user.id
    });

    throw error;
  }
}

/**
 * Get sync statistics for user
 * @param {Object} user - User object
 * @returns {Object} Sync statistics
 */
async function getSyncStatistics(user) {
  try {
    const stats = await SyncQueue.getStatsByCounty(user.county_id);

    return {
      success: true,
      pending_count: stats.pending || 0,
      syncing_count: stats.syncing || 0,
      synced_count: stats.synced || 0,
      failed_count: stats.failed || 0,
      last_sync: stats.last_sync || null
    };
  } catch (error) {
    logger.error('Failed to get sync statistics', {
      error: error.message,
      user_id: user.id
    });

    throw error;
  }
}

module.exports = {
  processBatch,
  processTransaction,
  validateTransaction,
  retrySyncItem,
  getSyncStatistics
};

// Made with Bob
