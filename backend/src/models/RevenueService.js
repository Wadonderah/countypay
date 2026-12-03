/**
 * Revenue Service Model
 * 
 * Handles revenue service-related database operations with county isolation.
 * Revenue services are the types of payments that can be collected (e.g., parking, licenses).
 */

const { query } = require('../config/db');
const logger = require('../config/logger');

/**
 * Get all revenue services for a county
 * @param {number} countyId - County ID
 * @param {Object} filters - Optional filters
 * @returns {Array} List of revenue services
 */
const getServicesByCounty = async (countyId, filters = {}) => {
  try {
    let queryText = `
      SELECT id, county_id, name, description, amount, amount_minor, currency,
             service_type, is_active, created_at, updated_at
      FROM revenue_services
      WHERE county_id = $1
    `;
    
    const params = [countyId];
    let paramIndex = 2;
    
    if (filters.service_type) {
      queryText += ` AND service_type = $${paramIndex}`;
      params.push(filters.service_type);
      paramIndex++;
    }
    
    if (filters.is_active !== undefined) {
      queryText += ` AND is_active = $${paramIndex}`;
      params.push(filters.is_active);
      paramIndex++;
    }

    const limit = filters.limit || 20;
    const offset = filters.offset || 0;
    queryText += ` ORDER BY name ASC LIMIT $${paramIndex} OFFSET $${paramIndex + 1}`;
    params.push(limit, offset);
    
    const result = await query(queryText, params);
    return result.rows;
  } catch (error) {
    logger.error('Service list query failed', { code: error.code });
    throw error;
  }
};

const getServiceCountByCounty = async (countyId, filters = {}) => {
  try {
    let queryText = 'SELECT COUNT(*) AS count FROM revenue_services WHERE county_id = $1';
    const params = [countyId];
    let paramIndex = 2;

    if (filters.service_type) {
      queryText += ` AND service_type = $${paramIndex}`;
      params.push(filters.service_type);
      paramIndex++;
    }
    if (filters.is_active !== undefined) {
      queryText += ` AND is_active = $${paramIndex}`;
      params.push(filters.is_active);
    }

    const result = await query(queryText, params);
    return Number.parseInt(result.rows[0].count, 10);
  } catch (error) {
    logger.error('Service count query failed', { code: error.code });
    throw error;
  }
};

/**
 * Get revenue service by ID with county isolation
 * @param {number} serviceId - Service ID
 * @param {number} countyId - County ID for isolation
 * @returns {Object} Service details
 */
const getServiceById = async (serviceId, countyId) => {
  try {
    const result = await query(
      `SELECT id, county_id, name, description, amount, amount_minor, currency,
              service_type, is_active, created_at, updated_at
       FROM revenue_services
       WHERE id = $1 AND county_id = $2`,
      [serviceId, countyId]
    );
    
    return result.rows[0] || null;
  } catch (error) {
    logger.error('Service lookup failed', { code: error.code });
    throw error;
  }
};

/**
 * Get service statistics
 * @param {number} serviceId - Service ID
 * @param {number} countyId - County ID for isolation
 * @returns {Object} Service statistics
 */
const getServiceStats = async (serviceId, countyId) => {
  try {
    const result = await query(
      `SELECT 
        rs.id,
        rs.name,
        rs.amount,
        rs.service_type,
        COUNT(DISTINCT t.id) as total_transactions,
        COALESCE(SUM(CASE WHEN t.status = 'completed' THEN t.amount ELSE 0 END), 0) as total_revenue,
        COALESCE(SUM(CASE WHEN t.status = 'completed' AND DATE(t.created_at) = CURRENT_DATE THEN t.amount ELSE 0 END), 0) as today_revenue,
        COALESCE(SUM(CASE WHEN t.status = 'completed' AND t.created_at >= CURRENT_DATE - INTERVAL '30 days' THEN t.amount ELSE 0 END), 0) as month_revenue
       FROM revenue_services rs
       LEFT JOIN transactions t ON t.service_id = rs.id
       WHERE rs.id = $1 AND rs.county_id = $2
       GROUP BY rs.id, rs.name, rs.amount, rs.service_type`,
      [serviceId, countyId]
    );
    
    return result.rows[0] || null;
  } catch (error) {
    logger.error('Service statistics query failed', { code: error.code });
    throw error;
  }
};

/**
 * Get popular services
 * @param {number} countyId - County ID
 * @param {number} limit - Number of services to return
 * @returns {Array} Popular services
 */
const getPopularServices = async (countyId, limit = 10) => {
  try {
    const result = await query(
      `SELECT 
        rs.id,
        rs.name,
        rs.amount,
        rs.service_type,
        COUNT(t.id) as transaction_count,
        COALESCE(SUM(CASE WHEN t.status = 'completed' THEN t.amount ELSE 0 END), 0) as total_revenue
       FROM revenue_services rs
       LEFT JOIN transactions t ON t.service_id = rs.id 
         AND t.created_at >= CURRENT_DATE - INTERVAL '30 days'
       WHERE rs.county_id = $1 AND rs.is_active = true
       GROUP BY rs.id, rs.name, rs.amount, rs.service_type
       ORDER BY transaction_count DESC
       LIMIT $2`,
      [countyId, limit]
    );
    
    return result.rows;
  } catch (error) {
    logger.error('Popular service query failed', { code: error.code });
    throw error;
  }
};

/**
 * Create new revenue service
 * @param {Object} serviceData - Service data
 * @returns {Object} Created service
 */
const createService = async (serviceData) => {
  try {
    const {
      countyId,
      name,
      description,
      amount,
      serviceType,
    } = serviceData;
    
    const result = await query(
      `INSERT INTO revenue_services (
        county_id, name, description, amount, service_type, 
        is_active, created_at, updated_at
      )
       VALUES ($1, $2, $3, $4, $5, true, NOW(), NOW())
       RETURNING id, county_id, name, description, amount, service_type, 
                 is_active, created_at, updated_at`,
      [countyId, name, description, amount, serviceType]
    );
    
    logger.info(`Revenue service created: ${name} in County ${countyId}`);
    return result.rows[0];
  } catch (error) {
    logger.error('Service creation failed', { code: error.code });
    throw error;
  }
};

/**
 * Update revenue service
 * @param {number} serviceId - Service ID
 * @param {number} countyId - County ID for isolation
 * @param {Object} serviceData - Updated service data
 * @returns {Object} Updated service
 */
const updateService = async (serviceId, countyId, serviceData) => {
  try {
    const {
      name,
      description,
      amount,
      serviceType,
      isActive,
    } = serviceData;
    
    const result = await query(
      `UPDATE revenue_services 
       SET name = $1, description = $2, amount = $3, service_type = $4, 
           is_active = $5, updated_at = NOW()
       WHERE id = $6 AND county_id = $7
       RETURNING id, county_id, name, description, amount, service_type, 
                 is_active, created_at, updated_at`,
      [name, description, amount, serviceType, isActive, serviceId, countyId]
    );
    
    if (result.rows.length === 0) {
      return null;
    }
    
    logger.info(`Revenue service updated: ${serviceId}`);
    return result.rows[0];
  } catch (error) {
    logger.error('Service update failed', { code: error.code });
    throw error;
  }
};

/**
 * Deactivate revenue service
 * @param {number} serviceId - Service ID
 * @param {number} countyId - County ID for isolation
 * @returns {boolean} Success status
 */
const deactivateService = async (serviceId, countyId) => {
  try {
    const result = await query(
      `UPDATE revenue_services 
       SET is_active = false, updated_at = NOW()
       WHERE id = $1 AND county_id = $2
       RETURNING id`,
      [serviceId, countyId]
    );
    
    if (result.rows.length === 0) {
      return false;
    }
    
    logger.info(`Revenue service deactivated: ${serviceId}`);
    return true;
  } catch (error) {
    logger.error('Service deactivation failed', { code: error.code });
    throw error;
  }
};

/**
 * Delete revenue service
 * @param {number} serviceId - Service ID
 * @param {number} countyId - County ID for isolation
 * @returns {boolean} Success status
 */
const deleteService = async (serviceId, countyId) => {
  try {
    // Check if service has transactions
    const checkResult = await query(
      `SELECT COUNT(*) as count FROM transactions WHERE service_id = $1`,
      [serviceId]
    );
    
    if (parseInt(checkResult.rows[0].count) > 0) {
      throw new Error('Cannot delete service with existing transactions. Consider deactivating instead.');
    }
    
    const result = await query(
      `DELETE FROM revenue_services WHERE id = $1 AND county_id = $2 RETURNING id`,
      [serviceId, countyId]
    );
    
    if (result.rows.length === 0) {
      return false;
    }
    
    logger.warn(`Revenue service deleted: ${serviceId}`);
    return true;
  } catch (error) {
    logger.error('Service deletion failed', { code: error.code });
    throw error;
  }
};

/**
 * Get service types for a county
 * @param {number} countyId - County ID
 * @returns {Array} List of unique service types
 */
const getServiceTypes = async (countyId) => {
  try {
    const result = await query(
      `SELECT DISTINCT service_type, COUNT(*) as count
       FROM revenue_services
       WHERE county_id = $1 AND is_active = true
       GROUP BY service_type
       ORDER BY service_type ASC`,
      [countyId]
    );
    
    return result.rows;
  } catch (error) {
    logger.error('Service type query failed', { code: error.code });
    throw error;
  }
};

module.exports = {
  getServicesByCounty,
  getServiceCountByCounty,
  getServiceById,
  getServiceStats,
  getPopularServices,
  createService,
  updateService,
  deactivateService,
  deleteService,
  getServiceTypes,
};

// Made with Bob
