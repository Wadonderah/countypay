/**
 * User Model
 * 
 * Handles user-related database operations with county isolation.
 * User storage keeps the original full_name and phone_number columns.
 */

const { query } = require('../config/db');
const bcrypt = require('bcrypt');
const { randomBytes } = require('node:crypto');
const logger = require('../config/logger');

const SALT_ROUNDS = 12;
let dummyPasswordHashPromise;

const hashPassword = (password) => bcrypt.hash(password, SALT_ROUNDS);
const getDummyPasswordHash = () => {
  if (!dummyPasswordHashPromise) {
    dummyPasswordHashPromise = bcrypt.hash(randomBytes(32).toString('base64url'), SALT_ROUNDS);
  }
  return dummyPasswordHashPromise;
};

/**
 * Get all users for a county
 * @param {number} countyId - County ID
 * @param {Object} filters - Optional filters (role, ward_id)
 * @returns {Array} List of users
 */
const getUsersByCounty = async (countyId, filters = {}) => {
  try {
    let queryText = `
      SELECT u.id, u.county_id, u.ward_id, u.email, u.full_name AS name,
             u.phone_number, u.role, u.is_active, u.created_at, u.updated_at,
             w.name as ward_name, w.code as ward_code
      FROM users u
      LEFT JOIN wards w ON w.id = u.ward_id
      WHERE u.county_id = $1
    `;
    
    const params = [countyId];
    let paramIndex = 2;
    
    if (filters.role) {
      queryText += ` AND u.role = $${paramIndex}`;
      params.push(filters.role);
      paramIndex++;
    }
    
    if (filters.ward_id) {
      queryText += ` AND u.ward_id = $${paramIndex}`;
      params.push(filters.ward_id);
      paramIndex++;
    }
    
    if (filters.is_active !== undefined) {
      queryText += ` AND u.is_active = $${paramIndex}`;
      params.push(filters.is_active);
      paramIndex++;
    }

    const limit = filters.limit || 20;
    const offset = filters.offset || 0;
    queryText += ` ORDER BY u.created_at DESC LIMIT $${paramIndex} OFFSET $${paramIndex + 1}`;
    params.push(limit, offset);
    
    const result = await query(queryText, params);
    return result.rows;
  } catch (error) {
    logger.error('Error fetching users by county', { code: error.code });
    throw error;
  }
};

const getUserCountByCounty = async (countyId, filters = {}) => {
  try {
    let queryText = 'SELECT COUNT(*) AS count FROM users WHERE county_id = $1';
    const params = [countyId];
    let paramIndex = 2;

    if (filters.role) {
      queryText += ` AND role = $${paramIndex}`;
      params.push(filters.role);
      paramIndex++;
    }

    if (filters.ward_id) {
      queryText += ` AND ward_id = $${paramIndex}`;
      params.push(filters.ward_id);
      paramIndex++;
    }

    if (filters.is_active !== undefined) {
      queryText += ` AND is_active = $${paramIndex}`;
      params.push(filters.is_active);
    }

    const result = await query(queryText, params);
    return Number.parseInt(result.rows[0].count, 10);
  } catch (error) {
    logger.error('Error counting users by county', { code: error.code });
    throw error;
  }
};

/**
 * Get user by ID with county isolation
 * @param {number} userId - User ID
 * @param {number} countyId - County ID for isolation
 * @returns {Object} User details
 */
const getUserById = async (userId, countyId) => {
  try {
    const result = await query(
      `SELECT u.id, u.county_id, u.ward_id, u.email, u.full_name AS name,
              u.phone_number, u.role, u.is_active, u.created_at, u.updated_at,
              w.name as ward_name, w.code as ward_code,
              c.name as county_name, c.code as county_code
       FROM users u
       LEFT JOIN wards w ON w.id = u.ward_id
       LEFT JOIN counties c ON c.id = u.county_id
       WHERE u.id = $1 AND u.county_id = $2`,
      [userId, countyId]
    );
    
    return result.rows[0] || null;
  } catch (error) {
    logger.error('Error fetching user by ID', { code: error.code });
    throw error;
  }
};

/**
 * Get user by email (for authentication)
 * @param {string} email - User email
 * @returns {Object} User details with password hash
 */
const getUserByEmail = async (email) => {
  try {
    const result = await query(
      `SELECT u.id, u.county_id, u.ward_id, u.email, u.password_hash, u.auth_version,
              u.full_name AS name, u.phone_number, u.role, u.is_active,
              u.created_at, u.updated_at,
              w.name AS ward_name, c.name AS county_name
       FROM users u
       LEFT JOIN wards w ON w.id = u.ward_id
       LEFT JOIN counties c ON c.id = u.county_id
       WHERE LOWER(u.email) = LOWER($1)`,
      [email]
    );
    
    return result.rows[0] || null;
  } catch (error) {
    logger.error('Error fetching user by email', { code: error.code });
    throw error;
  }
};

/**
 * Create new user
 * @param {Object} userData - User data
 * @returns {Object} Created user (without password)
 */
const createUser = async (userData) => {
  try {
    const {
      countyId,
      wardId,
      email,
      password,
      firstName,
      lastName,
      phone,
      role,
    } = userData;
    
    // Hash password
    const passwordHash = await hashPassword(password);
    
    const result = await query(
      `INSERT INTO users (
        county_id, ward_id, email, password_hash, full_name,
        phone_number, role, is_active, created_at, updated_at
      )
       VALUES ($1, $2, $3, $4, concat_ws(' ', $5, $6), $7, $8, true, NOW(), NOW())
       RETURNING id, county_id, ward_id, email, full_name AS name,
                 phone_number, role, is_active, created_at, updated_at`,
      [countyId, wardId, email.trim().toLowerCase(), passwordHash, firstName, lastName, phone, role]
    );
    return result.rows[0];
  } catch (error) {
    logger.error('Error creating user', { code: error.code });
    throw error;
  }
};

/**
 * Update user
 * @param {number} userId - User ID
 * @param {number} countyId - County ID for isolation
 * @param {Object} userData - Updated user data
 * @returns {Object} Updated user
 */
const updateUser = async (userId, countyId, userData) => {
  try {
    const {
      wardId,
      firstName,
      lastName,
      phone,
      role,
      isActive,
    } = userData;
    
    const result = await query(
      `UPDATE users 
       SET ward_id = $1, full_name = concat_ws(' ', $2, $3), phone_number = $4,
           role = $5, is_active = $6, updated_at = NOW()
       WHERE id = $7 AND county_id = $8
       RETURNING id, county_id, ward_id, email, full_name AS name,
                 phone_number, role, is_active, created_at, updated_at`,
      [wardId, firstName, lastName, phone, role, isActive, userId, countyId]
    );
    
    if (result.rows.length === 0) {
      return null;
    }
    
    logger.info(`User updated: ${userId}`);
    return result.rows[0];
  } catch (error) {
    logger.error('Error updating user', { code: error.code });
    throw error;
  }
};

/**
 * Update user password
 * @param {number} userId - User ID
 * @param {string} newPassword - New password
 * @returns {boolean} Success status
 */
const updatePassword = async (userId, newPassword) => {
  try {
    const passwordHash = await hashPassword(newPassword);
    
    const result = await query(
      `UPDATE users 
       SET password_hash = $1, updated_at = NOW()
       WHERE id = $2
       RETURNING id`,
      [passwordHash, userId]
    );
    
    if (result.rows.length === 0) {
      return false;
    }
    
    return true;
  } catch (error) {
    logger.error('Error updating password', { code: error.code });
    throw error;
  }
};

/**
 * Verify user password
 * @param {string} plainPassword - Plain text password
 * @param {string} passwordHash - Hashed password from database
 * @returns {boolean} Match status
 */
const verifyPassword = async (plainPassword, passwordHash) => {
  try {
    return await bcrypt.compare(plainPassword, passwordHash);
  } catch (error) {
    logger.error('Error verifying password', { code: error.code });
    throw error;
  }
};

/**
 * Deactivate user
 * @param {number} userId - User ID
 * @param {number} countyId - County ID for isolation
 * @returns {boolean} Success status
 */
const deactivateUser = async (userId, countyId) => {
  try {
    const result = await query(
      `UPDATE users 
       SET is_active = false, updated_at = NOW()
       WHERE id = $1 AND county_id = $2
       RETURNING id`,
      [userId, countyId]
    );
    
    if (result.rows.length === 0) {
      return false;
    }
    
    logger.info(`User deactivated: ${userId}`);
    return true;
  } catch (error) {
    logger.error('Error deactivating user', { code: error.code });
    throw error;
  }
};

/**
 * Delete user (hard delete - use with caution)
 * @param {number} userId - User ID
 * @param {number} countyId - County ID for isolation
 * @returns {boolean} Success status
 */
const deleteUser = async (userId, countyId) => {
  try {
    // Check if user has transactions
    const checkResult = await query(
      `SELECT COUNT(*) as count FROM transactions WHERE officer_id = $1`,
      [userId]
    );
    
    if (parseInt(checkResult.rows[0].count) > 0) {
      throw new Error('Cannot delete user with existing transactions. Consider deactivating instead.');
    }
    
    const result = await query(
      `DELETE FROM users WHERE id = $1 AND county_id = $2 RETURNING id`,
      [userId, countyId]
    );
    
    if (result.rows.length === 0) {
      return false;
    }
    
    logger.warn(`User deleted: ${userId}`);
    return true;
  } catch (error) {
    logger.error('Error deleting user', { code: error.code });
    throw error;
  }
};

/**
 * Get user statistics
 * @param {number} userId - User ID
 * @param {number} countyId - County ID for isolation
 * @returns {Object} User statistics
 */
const getUserStats = async (userId, countyId) => {
  try {
    const result = await query(
      `SELECT 
        u.id,
        u.email,
        u.full_name AS name,
        u.role,
        COUNT(DISTINCT t.id) as total_transactions,
        COALESCE(SUM(CASE WHEN t.status = 'completed' THEN t.amount ELSE 0 END), 0) as total_revenue,
        COALESCE(SUM(CASE WHEN t.status = 'completed' AND DATE(t.created_at) = CURRENT_DATE THEN t.amount ELSE 0 END), 0) as today_revenue
       FROM users u
       LEFT JOIN transactions t ON t.officer_id = u.id
       WHERE u.id = $1 AND u.county_id = $2
       GROUP BY u.id, u.email, u.full_name, u.role`,
      [userId, countyId]
    );
    
    return result.rows[0] || null;
  } catch (error) {
    logger.error('Error fetching user stats', { code: error.code });
    throw error;
  }
};

module.exports = {
  getUsersByCounty,
  getUserCountByCounty,
  getUserById,
  getUserByEmail,
  createUser,
  updateUser,
  updatePassword,
  hashPassword,
  getDummyPasswordHash,
  verifyPassword,
  deactivateUser,
  deleteUser,
  getUserStats,
};

// Made with Bob
