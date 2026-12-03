/**
 * Transaction Model
 * 
 * Handles transaction-related database operations with county isolation.
 * Core model for revenue collection tracking.
 */

const { query } = require('../config/db');
const logger = require('../config/logger');
const { randomUUID } = require('node:crypto');

/**
 * Get transactions for a county with filters
 * @param {number} countyId - County ID
 * @param {Object} filters - Optional filters
 * @returns {Array} List of transactions
 */
const getTransactionsByCounty = async (countyId, filters = {}) => {
  try {
    let queryText = `
      SELECT t.id, t.county_id, t.ward_id, t.officer_id, t.service_id,
             t.client_transaction_id, t.transaction_ref,
             t.amount_minor, t.currency, t.payment_status, t.sync_status,
             t.amount, t.payment_method, t.status,
             t.payer_name, t.payer_phone, t.recorded_at, t.received_at,
             t.mpesa_receipt_number AS mpesa_receipt, t.notes,
             t.created_at, t.updated_at,
             u.full_name as officer_name,
             w.name as ward_name,
             rs.name as service_name
      FROM transactions t
      LEFT JOIN users u ON u.id = t.officer_id
      LEFT JOIN wards w ON w.id = t.ward_id
      LEFT JOIN revenue_services rs ON rs.id = t.service_id
      WHERE t.county_id = $1
    `;
    
    const params = [countyId];
    let paramIndex = 2;
    
    if (filters.ward_id) {
      queryText += ` AND t.ward_id = $${paramIndex}`;
      params.push(filters.ward_id);
      paramIndex++;
    }
    
    if (filters.officer_id) {
      queryText += ` AND t.officer_id = $${paramIndex}`;
      params.push(filters.officer_id);
      paramIndex++;
    }
    
    if (filters.service_id) {
      queryText += ` AND t.service_id = $${paramIndex}`;
      params.push(filters.service_id);
      paramIndex++;
    }
    
    if (filters.payment_status || filters.status) {
      queryText += ` AND t.payment_status = $${paramIndex}`;
      params.push(filters.payment_status || filters.status);
      paramIndex++;
    }
    
    if (filters.payment_method) {
      queryText += ` AND t.payment_method = $${paramIndex}`;
      params.push(filters.payment_method);
      paramIndex++;
    }
    
    if (filters.date_from) {
      queryText += ` AND t.created_at >= $${paramIndex}`;
      params.push(filters.date_from);
      paramIndex++;
    }
    
    if (filters.date_to) {
      queryText += ` AND t.created_at < $${paramIndex}`;
      params.push(filters.date_to);
      paramIndex++;
    }
    
    // Pagination
    const limit = filters.limit || 50;
    const offset = filters.offset || 0;
    
    queryText += ` ORDER BY t.created_at DESC LIMIT $${paramIndex} OFFSET $${paramIndex + 1}`;
    params.push(limit, offset);
    
    const result = await query(queryText, params);
    return result.rows;
  } catch (error) {
    logger.error('Transaction list query failed', { code: error.code });
    throw error;
  }
};

/**
 * Get transaction count for filters
 * @param {number} countyId - County ID
 * @param {Object} filters - Optional filters
 * @returns {number} Transaction count
 */
const getTransactionCount = async (countyId, filters = {}) => {
  try {
    let queryText = `SELECT COUNT(*) as count FROM transactions WHERE county_id = $1`;
    const params = [countyId];
    let paramIndex = 2;
    
    if (filters.ward_id) {
      queryText += ` AND ward_id = $${paramIndex}`;
      params.push(filters.ward_id);
      paramIndex++;
    }
    
    if (filters.officer_id) {
      queryText += ` AND officer_id = $${paramIndex}`;
      params.push(filters.officer_id);
      paramIndex++;
    }
    
    if (filters.payment_status || filters.status) {
      queryText += ` AND payment_status = $${paramIndex}`;
      params.push(filters.payment_status || filters.status);
      paramIndex++;
    }

    if (filters.payment_method) {
      queryText += ` AND payment_method = $${paramIndex}`;
      params.push(filters.payment_method);
      paramIndex++;
    }

    if (filters.service_id) {
      queryText += ` AND service_id = $${paramIndex}`;
      params.push(filters.service_id);
      paramIndex++;
    }

    if (filters.date_from) {
      queryText += ` AND created_at >= $${paramIndex}`;
      params.push(filters.date_from);
      paramIndex++;
    }

    if (filters.date_to) {
      queryText += ` AND created_at < $${paramIndex}`;
      params.push(filters.date_to);
    }
    
    const result = await query(queryText, params);
    return parseInt(result.rows[0].count);
  } catch (error) {
    logger.error('Transaction count query failed', { code: error.code });
    throw error;
  }
};

/**
 * Get transaction by ID with county isolation
 * @param {number} transactionId - Transaction ID
 * @param {number} countyId - County ID for isolation
 * @returns {Object} Transaction details
 */
const getTransactionById = async (transactionId, countyId) => {
  try {
    const result = await query(
      `SELECT t.*, 
              u.full_name as officer_name,
              u.email as officer_email,
              w.name as ward_name,
              rs.name as service_name,
              rs.service_type
       FROM transactions t
       LEFT JOIN users u ON u.id = t.officer_id
       LEFT JOIN wards w ON w.id = t.ward_id
       LEFT JOIN revenue_services rs ON rs.id = t.service_id
       WHERE t.id = $1 AND t.county_id = $2`,
      [transactionId, countyId]
    );
    
    return result.rows[0] || null;
  } catch (error) {
    logger.error('Transaction lookup failed', { code: error.code });
    throw error;
  }
};

const getTransactionByClientTransactionId = async (clientTransactionId, countyId) => {
  try {
    const result = await query(
      `SELECT id FROM transactions
       WHERE client_transaction_id = $1 AND county_id = $2`,
      [clientTransactionId, countyId]
    );
    if (result.rows.length === 0) return null;
    return getTransactionById(result.rows[0].id, countyId);
  } catch (error) {
    logger.error('Transaction idempotency lookup failed', { code: error.code });
    throw error;
  }
};

const matchesCreateRequest = (existing, request) => {
  const sameRecordedAt = request.recordedAt == null
    || (existing.recorded_at != null
      && new Date(existing.recorded_at).getTime() === new Date(request.recordedAt).getTime());
  return Number(existing.county_id) === Number(request.countyId)
    && Number(existing.officer_id) === Number(request.officerId)
    && Number(existing.ward_id) === Number(request.wardId)
    && Number(existing.service_id) === Number(request.serviceId)
    && Number(existing.amount_minor) === request.amountMinor
    && String(existing.currency || 'KES').trim() === request.currency
    && existing.payment_method === request.paymentMethod
    && (existing.payer_name || null) === (request.payerName || null)
    && (existing.payer_phone || null) === (request.payerPhone || null)
    && (existing.notes || null) === (request.notes || null)
    && sameRecordedAt;
};

/**
 * Create new transaction
 * @param {Object} transactionData - Transaction data
 * @returns {Object} Created transaction
 */
const createTransaction = async (transactionData) => {
  try {
    const {
      countyId,
      wardId,
      officerId,
      serviceId,
      transactionRef,
      clientTransactionId = randomUUID(),
      amountMinor: requestedAmountMinor,
      amount,
      currency = 'KES',
      paymentMethod,
      paymentStatus: requestedPaymentStatus,
      status,
      syncStatus = 'synced',
      payerName,
      payerPhone,
      mpesaReceipt,
      notes,
      recordedAt,
    } = transactionData;

    const amountMinor = requestedAmountMinor ?? Math.round(Number(amount) * 100);
    const paymentStatus = requestedPaymentStatus || status || (paymentMethod === 'cash' ? 'completed' : 'pending');
    const parsedRecordedAt = recordedAt ? new Date(recordedAt) : new Date();
    if (!Number.isSafeInteger(amountMinor) || amountMinor <= 0) {
      throw new Error('amountMinor must be a positive safe integer');
    }
    if (Number.isNaN(parsedRecordedAt.getTime())) {
      throw new Error('recordedAt must be a valid timestamp');
    }

    const inserted = await query(
      `INSERT INTO transactions (
        county_id, ward_id, officer_id, service_id, transaction_ref,
        client_transaction_id, amount_minor, currency, payment_method,
        payment_status, sync_status, payer_name, payer_phone,
        mpesa_receipt_number, notes, recorded_at
      )
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16)
       ON CONFLICT (client_transaction_id) DO NOTHING
       RETURNING id`,
      [
        countyId, wardId, officerId, serviceId, transactionRef, clientTransactionId,
        amountMinor, currency, paymentMethod, paymentStatus, syncStatus,
        payerName ?? null, payerPhone ?? null, mpesaReceipt ?? null,
        notes ?? null, parsedRecordedAt,
      ]
    );

    if (inserted.rows.length > 0) {
      const transaction = await getTransactionById(inserted.rows[0].id, countyId);
      logger.info(`Transaction created: ${transactionRef} - ${amountMinor} KES minor units`);
      return { ...transaction, replayed: false };
    }

    const existingResult = await query(
      `SELECT * FROM transactions
       WHERE client_transaction_id = $1 AND county_id = $2`,
      [clientTransactionId, countyId]
    );
    const existing = existingResult.rows[0];
    if (!existing) {
      return { idempotencyConflict: true };
    }

    const sameRequest = matchesCreateRequest(existing, {
      countyId,
      wardId,
      officerId,
      serviceId,
      amountMinor,
      currency,
      paymentMethod,
      payerName,
      payerPhone,
      notes,
      recordedAt,
    });
    if (!sameRequest) {
      return { idempotencyConflict: true };
    }

    const transaction = await getTransactionById(existing.id, countyId);
    return { ...transaction, replayed: true };
  } catch (error) {
    logger.error('Transaction creation failed', { code: error.code });
    throw error;
  }
};

/**
 * Get revenue summary
 * @param {number} countyId - County ID
 * @param {Object} filters - Optional filters
 * @returns {Object} Revenue summary
 */
const getRevenueSummary = async (countyId, filters = {}) => {
  try {
    let queryText = `
      SELECT 
        COUNT(*) as total_transactions,
        COALESCE(SUM(CASE WHEN payment_status = 'completed' THEN amount_minor ELSE 0 END), 0) as revenue_minor,
        COUNT(CASE WHEN payment_status = 'completed' THEN 1 END) as completed_count,
        COUNT(CASE WHEN payment_status = 'pending' THEN 1 END) as pending_count,
        COUNT(CASE WHEN payment_status = 'failed' THEN 1 END) as failed_count
      FROM transactions
      WHERE county_id = $1
    `;
    
    const params = [countyId];
    let paramIndex = 2;
    
    if (filters.date_from) {
      queryText += ` AND created_at >= $${paramIndex}`;
      params.push(filters.date_from);
      paramIndex++;
    }
    
    if (filters.date_to) {
      queryText += ` AND created_at <= $${paramIndex}`;
      params.push(filters.date_to);
      paramIndex++;
    }
    
    if (filters.ward_id) {
      queryText += ` AND ward_id = $${paramIndex}`;
      params.push(filters.ward_id);
      paramIndex++;
    }

    if (filters.officer_id) {
      queryText += ` AND officer_id = $${paramIndex}`;
      params.push(filters.officer_id);
      paramIndex++;
    }
    
    const result = await query(queryText, params);
    return result.rows[0];
  } catch (error) {
    logger.error('Revenue summary query failed', { code: error.code });
    throw error;
  }
};

/**
 * Generate unique transaction reference
 * @param {number} countyId - County ID
 * @returns {string} Transaction reference
 */
const generateTransactionRef = (countyId) => {
  const timestamp = Date.now();
  const random = Math.floor(Math.random() * 10000).toString().padStart(4, '0');
  return `TXN${countyId}${timestamp}${random}`;
};

module.exports = {
  getTransactionsByCounty,
  getTransactionCount,
  getTransactionById,
  getTransactionByClientTransactionId,
  matchesCreateRequest,
  createTransaction,
  getRevenueSummary,
  generateTransactionRef,
};

// Made with Bob
