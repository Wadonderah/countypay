/**
 * County Model
 * 
 * Handles county-related database operations.
 * Counties are the top-level entities in the multi-tenant system.
 */

const { query } = require('../config/db');
const logger = require('../config/logger');

/**
 * Get all counties
 * @returns {Array} List of all counties
 */
const getAllCounties = async () => {
  try {
    const result = await query(
      `SELECT id, name, code, created_at, updated_at 
       FROM counties 
       ORDER BY name ASC`
    );
    
    return result.rows;
  } catch (error) {
    logger.error('County list query failed', { code: error.code });
    throw error;
  }
};

/**
 * Get county by ID
 * @param {number} countyId - County ID
 * @returns {Object} County details
 */
const getCountyById = async (countyId) => {
  try {
    const result = await query(
      `SELECT id, name, code, created_at, updated_at 
       FROM counties 
       WHERE id = $1`,
      [countyId]
    );
    
    return result.rows[0] || null;
  } catch (error) {
    logger.error('County lookup failed', { code: error.code });
    throw error;
  }
};

/**
 * Get county by code
 * @param {string} code - County code
 * @returns {Object} County details
 */
const getCountyByCode = async (code) => {
  try {
    const result = await query(
      `SELECT id, name, code, created_at, updated_at 
       FROM counties 
       WHERE code = $1`,
      [code]
    );
    
    return result.rows[0] || null;
  } catch (error) {
    logger.error('County code lookup failed', { code: error.code });
    throw error;
  }
};

/**
 * Get county statistics
 * @param {number} countyId - County ID
 * @returns {Object} County statistics
 */
const getCountyStats = async (countyId) => {
  try {
    const result = await query(
      `SELECT 
        c.id,
        c.name,
        c.code,
        COUNT(DISTINCT w.id) as total_wards,
        COUNT(DISTINCT u.id) as total_users,
        COUNT(DISTINCT t.id) as total_transactions,
        COALESCE(SUM(t.amount), 0) as total_revenue
       FROM counties c
       LEFT JOIN wards w ON w.county_id = c.id
       LEFT JOIN users u ON u.county_id = c.id
       LEFT JOIN transactions t ON t.county_id = c.id AND t.status = 'completed'
       WHERE c.id = $1
       GROUP BY c.id, c.name, c.code`,
      [countyId]
    );
    
    return result.rows[0] || null;
  } catch (error) {
    logger.error('County statistics query failed', { code: error.code });
    throw error;
  }
};

/**
 * Create new county
 * @param {Object} countyData - County data
 * @returns {Object} Created county
 */
const createCounty = async (countyData) => {
  try {
    const { name, code } = countyData;
    
    const result = await query(
      `INSERT INTO counties (name, code, created_at, updated_at)
       VALUES ($1, $2, NOW(), NOW())
       RETURNING id, name, code, created_at, updated_at`,
      [name, code]
    );
    
    logger.info(`County created: ${name} (${code})`);
    return result.rows[0];
  } catch (error) {
    logger.error('County creation failed', { code: error.code });
    throw error;
  }
};

/**
 * Update county
 * @param {number} countyId - County ID
 * @param {Object} countyData - Updated county data
 * @returns {Object} Updated county
 */
const updateCounty = async (countyId, countyData) => {
  try {
    const { name, code } = countyData;
    
    const result = await query(
      `UPDATE counties 
       SET name = $1, code = $2, updated_at = NOW()
       WHERE id = $3
       RETURNING id, name, code, created_at, updated_at`,
      [name, code, countyId]
    );
    
    if (result.rows.length === 0) {
      return null;
    }
    
    logger.info(`County updated: ${countyId}`);
    return result.rows[0];
  } catch (error) {
    logger.error('County update failed', { code: error.code });
    throw error;
  }
};

/**
 * Delete county (soft delete - should be used with caution)
 * @param {number} countyId - County ID
 * @returns {boolean} Success status
 */
const deleteCounty = async (countyId) => {
  try {
    // Check if county has any data
    const statsResult = await query(
      `SELECT 
        COUNT(DISTINCT w.id) as wards,
        COUNT(DISTINCT u.id) as users,
        COUNT(DISTINCT t.id) as transactions
       FROM counties c
       LEFT JOIN wards w ON w.county_id = c.id
       LEFT JOIN users u ON u.county_id = c.id
       LEFT JOIN transactions t ON t.county_id = c.id
       WHERE c.id = $1`,
      [countyId]
    );
    
    const stats = statsResult.rows[0];
    if (stats.wards > 0 || stats.users > 0 || stats.transactions > 0) {
      throw new Error('Cannot delete county with existing data');
    }
    
    const result = await query(
      `DELETE FROM counties WHERE id = $1 RETURNING id`,
      [countyId]
    );
    
    if (result.rows.length === 0) {
      return false;
    }
    
    logger.warn(`County deleted: ${countyId}`);
    return true;
  } catch (error) {
    logger.error('County deletion failed', { code: error.code });
    throw error;
  }
};

module.exports = {
  getAllCounties,
  getCountyById,
  getCountyByCode,
  getCountyStats,
  createCounty,
  updateCounty,
  deleteCounty,
};

// Made with Bob
