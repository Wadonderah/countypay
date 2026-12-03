/**
 * Ward Model
 * 
 * Handles ward-related database operations with county isolation.
 * Wards are sub-divisions within counties.
 */

const { query } = require('../config/db');
const logger = require('../config/logger');

/**
 * Get all wards for a county
 * @param {number} countyId - County ID
 * @returns {Array} List of wards
 */
const getWardsByCounty = async (countyId, filters = {}) => {
  try {
    const result = await query(
      `SELECT id, county_id, name, code, created_at, updated_at 
       FROM wards 
       WHERE county_id = $1
       ORDER BY name ASC
       LIMIT $2 OFFSET $3`,
      [countyId, filters.limit || 20, filters.offset || 0]
    );
    
    return result.rows;
  } catch (error) {
    logger.error('Ward list query failed', { code: error.code });
    throw error;
  }
};

const getWardCountByCounty = async (countyId) => {
  try {
    const result = await query(
      'SELECT COUNT(*) AS count FROM wards WHERE county_id = $1',
      [countyId]
    );
    return Number.parseInt(result.rows[0].count, 10);
  } catch (error) {
    logger.error('Ward count query failed', { code: error.code });
    throw error;
  }
};

/**
 * Get ward by ID with county isolation
 * @param {number} wardId - Ward ID
 * @param {number} countyId - County ID for isolation
 * @returns {Object} Ward details
 */
const getWardById = async (wardId, countyId) => {
  try {
    const result = await query(
      `SELECT id, county_id, name, code, created_at, updated_at 
       FROM wards 
       WHERE id = $1 AND county_id = $2`,
      [wardId, countyId]
    );
    
    return result.rows[0] || null;
  } catch (error) {
    logger.error('Ward lookup failed', { code: error.code });
    throw error;
  }
};

/**
 * Get ward by code within a county
 * @param {string} code - Ward code
 * @param {number} countyId - County ID
 * @returns {Object} Ward details
 */
const getWardByCode = async (code, countyId) => {
  try {
    const result = await query(
      `SELECT id, county_id, name, code, created_at, updated_at 
       FROM wards 
       WHERE code = $1 AND county_id = $2`,
      [code, countyId]
    );
    
    return result.rows[0] || null;
  } catch (error) {
    logger.error('Ward code lookup failed', { code: error.code });
    throw error;
  }
};

/**
 * Get ward statistics
 * @param {number} wardId - Ward ID
 * @param {number} countyId - County ID for isolation
 * @returns {Object} Ward statistics
 */
const getWardStats = async (wardId, countyId) => {
  try {
    const result = await query(
      `SELECT 
        w.id,
        w.name,
        w.code,
        w.county_id,
        COUNT(DISTINCT u.id) as total_officers,
        COUNT(DISTINCT t.id) as total_transactions,
        COALESCE(SUM(CASE WHEN t.status = 'completed' THEN t.amount ELSE 0 END), 0) as total_revenue,
        COALESCE(SUM(CASE WHEN t.status = 'completed' AND DATE(t.created_at) = CURRENT_DATE THEN t.amount ELSE 0 END), 0) as today_revenue
       FROM wards w
       LEFT JOIN users u ON u.ward_id = w.id AND u.role = 'officer'
       LEFT JOIN transactions t ON t.ward_id = w.id
       WHERE w.id = $1 AND w.county_id = $2
       GROUP BY w.id, w.name, w.code, w.county_id`,
      [wardId, countyId]
    );
    
    return result.rows[0] || null;
  } catch (error) {
    logger.error('Ward statistics query failed', { code: error.code });
    throw error;
  }
};

/**
 * Get ward performance comparison
 * @param {number} countyId - County ID
 * @param {string} period - Period ('today', 'week', 'month')
 * @returns {Array} Ward performance data
 */
const getWardPerformance = async (countyId, period = 'month') => {
  try {
    let dateFilter = '';
    
    switch (period) {
      case 'today':
        dateFilter = "AND DATE(t.created_at) = CURRENT_DATE";
        break;
      case 'week':
        dateFilter = "AND t.created_at >= CURRENT_DATE - INTERVAL '7 days'";
        break;
      case 'month':
        dateFilter = "AND t.created_at >= CURRENT_DATE - INTERVAL '30 days'";
        break;
      default:
        dateFilter = "AND t.created_at >= CURRENT_DATE - INTERVAL '30 days'";
    }
    
    const result = await query(
      `SELECT 
        w.id,
        w.name,
        w.code,
        COUNT(DISTINCT t.id) as transaction_count,
        COALESCE(SUM(CASE WHEN t.status = 'completed' THEN t.amount ELSE 0 END), 0) as total_revenue,
        COUNT(DISTINCT u.id) as officer_count
       FROM wards w
       LEFT JOIN transactions t ON t.ward_id = w.id ${dateFilter}
       LEFT JOIN users u ON u.ward_id = w.id AND u.role = 'officer'
       WHERE w.county_id = $1
       GROUP BY w.id, w.name, w.code
       ORDER BY total_revenue DESC`,
      [countyId]
    );
    
    return result.rows;
  } catch (error) {
    logger.error('Ward performance query failed', { code: error.code });
    throw error;
  }
};

/**
 * Create new ward
 * @param {Object} wardData - Ward data
 * @returns {Object} Created ward
 */
const createWard = async (wardData) => {
  try {
    const { countyId, name, code } = wardData;
    
    const result = await query(
      `INSERT INTO wards (county_id, name, code, created_at, updated_at)
       VALUES ($1, $2, $3, NOW(), NOW())
       RETURNING id, county_id, name, code, created_at, updated_at`,
      [countyId, name, code]
    );
    
    logger.info(`Ward created: ${name} (${code}) in County ${countyId}`);
    return result.rows[0];
  } catch (error) {
    logger.error('Ward creation failed', { code: error.code });
    throw error;
  }
};

/**
 * Update ward
 * @param {number} wardId - Ward ID
 * @param {number} countyId - County ID for isolation
 * @param {Object} wardData - Updated ward data
 * @returns {Object} Updated ward
 */
const updateWard = async (wardId, countyId, wardData) => {
  try {
    const { name, code } = wardData;
    
    const result = await query(
      `UPDATE wards 
       SET name = $1, code = $2, updated_at = NOW()
       WHERE id = $3 AND county_id = $4
       RETURNING id, county_id, name, code, created_at, updated_at`,
      [name, code, wardId, countyId]
    );
    
    if (result.rows.length === 0) {
      return null;
    }
    
    logger.info(`Ward updated: ${wardId}`);
    return result.rows[0];
  } catch (error) {
    logger.error('Ward update failed', { code: error.code });
    throw error;
  }
};

/**
 * Delete ward
 * @param {number} wardId - Ward ID
 * @param {number} countyId - County ID for isolation
 * @returns {boolean} Success status
 */
const deleteWard = async (wardId, countyId) => {
  try {
    // Check if ward has any users or transactions
    const checkResult = await query(
      `SELECT 
        COUNT(DISTINCT u.id) as users,
        COUNT(DISTINCT t.id) as transactions
       FROM wards w
       LEFT JOIN users u ON u.ward_id = w.id
       LEFT JOIN transactions t ON t.ward_id = w.id
       WHERE w.id = $1 AND w.county_id = $2`,
      [wardId, countyId]
    );
    
    const stats = checkResult.rows[0];
    if (stats.users > 0 || stats.transactions > 0) {
      throw new Error('Cannot delete ward with existing users or transactions');
    }
    
    const result = await query(
      `DELETE FROM wards WHERE id = $1 AND county_id = $2 RETURNING id`,
      [wardId, countyId]
    );
    
    if (result.rows.length === 0) {
      return false;
    }
    
    logger.warn(`Ward deleted: ${wardId}`);
    return true;
  } catch (error) {
    logger.error('Ward deletion failed', { code: error.code });
    throw error;
  }
};

module.exports = {
  getWardsByCounty,
  getWardCountByCounty,
  getWardById,
  getWardByCode,
  getWardStats,
  getWardPerformance,
  createWard,
  updateWard,
  deleteWard,
};

// Made with Bob
