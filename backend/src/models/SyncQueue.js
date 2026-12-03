/**
 * Sync Queue Model
 * 
 * Handles offline sync queue operations with county isolation.
 * Manages pending transactions from offline devices.
 */

const { query } = require('../config/db');
const logger = require('../config/logger');

/**
 * Get pending sync items for a county
 * @param {number} countyId - County ID
 * @param {Object} filters - Optional filters
 * @returns {Array} List of pending sync items
 */
const getPendingSyncItems = async (countyId, filters = {}) => {
  try {
    let queryText = `
      SELECT sq.id, sq.county_id, sq.transaction_id, sq.payload, 
             sq.retry_count, sq.status, sq.error_message,
             sq.created_at, sq.updated_at,
             t.transaction_ref, t.amount
      FROM sync_queue sq
      LEFT JOIN transactions t ON t.id = sq.transaction_id
      WHERE sq.county_id = $1 AND sq.status = 'pending'
    `;
    
    const params = [countyId];
    let paramIndex = 2;
    
    if (filters.max_retry_count) {
      queryText += ` AND sq.retry_count < $${paramIndex}`;
      params.push(filters.max_retry_count);
      paramIndex++;
    }
    
    queryText += ` ORDER BY sq.created_at ASC`;
    
    if (filters.limit) {
      queryText += ` LIMIT $${paramIndex}`;
      params.push(filters.limit);
    }
    
    const result = await query(queryText, params);
    return result.rows;
  } catch (error) {
    logger.error('Pending sync lookup failed', { code: error.code });
    throw error;
  }
};

/**
 * Get sync item by ID with county isolation
 * @param {number} syncId - Sync queue ID
 * @param {number} countyId - County ID for isolation
 * @returns {Object} Sync item details
 */
const getSyncItemById = async (syncId, countyId) => {
  try {
    const result = await query(
      `SELECT sq.*, t.transaction_ref, t.amount
       FROM sync_queue sq
       LEFT JOIN transactions t ON t.id = sq.transaction_id
       WHERE sq.id = $1 AND sq.county_id = $2`,
      [syncId, countyId]
    );
    
    return result.rows[0] || null;
  } catch (error) {
    logger.error('Sync item lookup failed', { code: error.code });
    throw error;
  }
};

/**
 * Add item to sync queue
 * @param {Object} syncData - Sync queue data
 * @returns {Object} Created sync item
 */
const addToSyncQueue = async (syncData) => {
  try {
    const {
      countyId,
      transactionId,
      payload,
    } = syncData;
    
    const result = await query(
      `INSERT INTO sync_queue (
        county_id, transaction_id, payload, retry_count, status,
        created_at, updated_at
      )
       VALUES ($1, $2, $3, 0, 'pending', NOW(), NOW())
       RETURNING *`,
      [countyId, transactionId, JSON.stringify(payload)]
    );
    
    logger.info(`Item added to sync queue: Transaction ${transactionId}`);
    return result.rows[0];
  } catch (error) {
    logger.error('Sync item creation failed', { code: error.code });
    throw error;
  }
};

/**
 * Update sync item status
 * @param {number} syncId - Sync queue ID
 * @param {number} countyId - County ID for isolation
 * @param {string} status - New status ('pending', 'processing', 'completed', 'failed')
 * @param {Object} additionalData - Additional data to update
 * @returns {Object} Updated sync item
 */
const updateSyncStatus = async (syncId, countyId, status, additionalData = {}) => {
  try {
    const { errorMessage, incrementRetry } = additionalData;
    
    let queryText = `UPDATE sync_queue SET status = $1, updated_at = NOW()`;
    const params = [status];
    let paramIndex = 2;
    
    if (incrementRetry) {
      queryText += `, retry_count = retry_count + 1`;
    }
    
    if (errorMessage) {
      queryText += `, error_message = $${paramIndex}`;
      params.push(errorMessage);
      paramIndex++;
    }
    
    queryText += ` WHERE id = $${paramIndex} AND county_id = $${paramIndex + 1} RETURNING *`;
    params.push(syncId, countyId);
    
    const result = await query(queryText, params);
    
    if (result.rows.length === 0) {
      return null;
    }
    
    logger.info(`Sync item status updated: ${syncId} -> ${status}`);
    return result.rows[0];
  } catch (error) {
    logger.error('Sync status update failed', { code: error.code });
    throw error;
  }
};

/**
 * Mark sync item as completed
 * @param {number} syncId - Sync queue ID
 * @param {number} countyId - County ID for isolation
 * @returns {boolean} Success status
 */
const markSyncCompleted = async (syncId, countyId) => {
  try {
    const result = await query(
      `UPDATE sync_queue 
       SET status = 'completed', updated_at = NOW()
       WHERE id = $1 AND county_id = $2
       RETURNING id`,
      [syncId, countyId]
    );
    
    if (result.rows.length === 0) {
      return false;
    }
    
    logger.info(`Sync item marked as completed: ${syncId}`);
    return true;
  } catch (error) {
    logger.error('Sync completion update failed', { code: error.code });
    throw error;
  }
};

/**
 * Mark sync item as failed
 * @param {number} syncId - Sync queue ID
 * @param {number} countyId - County ID for isolation
 * @param {string} errorMessage - Error message
 * @returns {boolean} Success status
 */
const markSyncFailed = async (syncId, countyId, errorMessage) => {
  try {
    const result = await query(
      `UPDATE sync_queue 
       SET status = 'failed', error_message = $1, retry_count = retry_count + 1, updated_at = NOW()
       WHERE id = $2 AND county_id = $3
       RETURNING id`,
      [errorMessage, syncId, countyId]
    );
    
    if (result.rows.length === 0) {
      return false;
    }
    
    logger.warn(`Sync item marked as failed: ${syncId} - ${errorMessage}`);
    return true;
  } catch (error) {
    logger.error('Sync failure update failed', { code: error.code });
    throw error;
  }
};

/**
 * Get sync queue statistics
 * @param {number} countyId - County ID
 * @returns {Object} Sync queue statistics
 */
const getSyncQueueStats = async (countyId, officerId) => {
  try {
    const result = await query(
      `SELECT 
        COUNT(*) as total_items,
        COUNT(CASE WHEN sq.status = 'pending' THEN 1 END) as pending_count,
        COUNT(CASE WHEN sq.status = 'processing' THEN 1 END) as processing_count,
        COUNT(CASE WHEN sq.status = 'completed' THEN 1 END) as completed_count,
        COUNT(CASE WHEN sq.status = 'failed' THEN 1 END) as failed_count,
        AVG(sq.retry_count) as avg_retry_count,
        MAX(sq.retry_count) as max_retry_count
       FROM sync_queue sq
       JOIN transactions t ON t.id = sq.transaction_id AND t.county_id = sq.county_id
       WHERE sq.county_id = $1 AND t.officer_id = $2`,
      [countyId, officerId]
    );
    
    return result.rows[0];
  } catch (error) {
    logger.error('Sync summary query failed', { code: error.code });
    throw error;
  }
};

/**
 * Delete completed sync items older than specified days
 * @param {number} countyId - County ID
 * @param {number} daysOld - Number of days
 * @returns {number} Number of deleted items
 */
const cleanupCompletedItems = async (countyId, daysOld = 30) => {
  try {
    const result = await query(
      `DELETE FROM sync_queue
       WHERE county_id = $1 
         AND status = 'completed'
         AND updated_at < NOW() - INTERVAL '${daysOld} days'
       RETURNING id`,
      [countyId]
    );
    
    const deletedCount = result.rows.length;
    if (deletedCount > 0) {
      logger.info(`Cleaned up ${deletedCount} completed sync items for County ${countyId}`);
    }
    
    return deletedCount;
  } catch (error) {
    logger.error('Sync queue cleanup failed', { code: error.code });
    throw error;
  }
};

/**
 * Retry failed sync items
 * @param {number} countyId - County ID
 * @param {number} maxRetries - Maximum retry count to consider
 * @returns {number} Number of items reset for retry
 */
const retryFailedItems = async (countyId, maxRetries = 3) => {
  try {
    const result = await query(
      `UPDATE sync_queue
       SET status = 'pending', updated_at = NOW()
       WHERE county_id = $1 
         AND status = 'failed'
         AND retry_count < $2
       RETURNING id`,
      [countyId, maxRetries]
    );
    
    const retryCount = result.rows.length;
    if (retryCount > 0) {
      logger.info(`Reset ${retryCount} failed sync items for retry in County ${countyId}`);
    }
    
    return retryCount;
  } catch (error) {
    logger.error('Failed sync retry update failed', { code: error.code });
    throw error;
  }
};

/**
 * Batch process sync queue items
 * @param {number} countyId - County ID
 * @param {number} batchSize - Number of items to process
 * @returns {Array} Batch of items to process
 */
const getBatchForProcessing = async (countyId, batchSize = 10) => {
  try {
    // Mark items as processing
    const result = await query(
      `UPDATE sync_queue
       SET status = 'processing', updated_at = NOW()
       WHERE id IN (
         SELECT id FROM sync_queue
         WHERE county_id = $1 AND status = 'pending' AND retry_count < 5
         ORDER BY created_at ASC
         LIMIT $2
       )
       RETURNING *`,
      [countyId, batchSize]
    );
    
    logger.info(`Retrieved ${result.rows.length} items for batch processing`);
    return result.rows;
  } catch (error) {
    logger.error('Sync batch lookup failed', { code: error.code });
    throw error;
  }
};

module.exports = {
  getPendingSyncItems,
  getSyncItemById,
  addToSyncQueue,
  updateSyncStatus,
  markSyncCompleted,
  markSyncFailed,
  getSyncQueueStats,
  cleanupCompletedItems,
  retryFailedItems,
  getBatchForProcessing,
};

// Made with Bob
