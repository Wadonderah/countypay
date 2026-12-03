/**
 * JWT County Extraction Middleware
 * 
 * Specialized middleware for extracting and validating county_id from JWT tokens.
 * This is a reference implementation showing the isolation strategy.
 */

const { verifyAccessToken } = require('../config/jwt');
const logger = require('../config/logger');

/**
 * Extract county_id from JWT token
 * This is the core of the multi-tenant isolation strategy
 * 
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 * @param {Function} next - Express next middleware function
 */
const extractCountyFromJWT = (req, res, next) => {
  try {
    // Get token from Authorization header
    const authHeader = req.headers.authorization;
    
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      return res.status(401).json({
        success: false,
        error: 'No authentication token provided',
      });
    }

    const token = authHeader.split(' ')[1];

    // Verify and decode token
    const decoded = verifyAccessToken(token);

    // Extract county_id from token payload
    const countyId = decoded.countyId;

    if (!countyId) {
      logger.error(`JWT token missing county_id for user: ${decoded.userId}`);
      return res.status(403).json({
        success: false,
        error: 'Invalid token: County information missing',
      });
    }

    // Attach county_id to request object
    req.countyId = countyId;
    
    // Also attach full user info for convenience
    req.user = {
      userId: decoded.userId,
      email: decoded.email,
      role: decoded.role,
      countyId: decoded.countyId,
      wardId: decoded.wardId,
    };

    // Log county access for audit trail
    logger.debug(`County access: User ${decoded.userId} accessing County ${countyId}`);

    next();
  } catch (error) {
    logger.error('Legacy JWT county extraction failed', { code: error.code });
    
    if (error.message === 'Token expired') {
      return res.status(401).json({
        success: false,
        error: 'Token expired',
      });
    }
    
    return res.status(401).json({
      success: false,
      error: 'Invalid authentication token',
    });
  }
};

/**
 * Validate that request body county_id matches JWT county_id
 * Prevents users from attempting to create/update resources in other counties
 * 
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 * @param {Function} next - Express next middleware function
 */
const validateBodyCountyId = (req, res, next) => {
  const jwtCountyId = req.countyId;
  const bodyCountyId = req.body.county_id || req.body.countyId;

  // If no county_id in body, it will be added from JWT
  if (!bodyCountyId) {
    return next();
  }

  // Ensure body county_id matches JWT county_id
  if (parseInt(bodyCountyId) !== parseInt(jwtCountyId)) {
    logger.warn(`County mismatch attempt: User ${req.user.userId} (County ${jwtCountyId}) tried to use County ${bodyCountyId}`);
    
    return res.status(403).json({
      success: false,
      error: 'Cannot create or update resources for other counties',
    });
  }

  next();
};

/**
 * Validate that URL parameter county_id matches JWT county_id
 * Prevents users from accessing other counties' resources via URL manipulation
 * 
 * @param {Object} req - Express request object
 * @param {Object} res - Express response object
 * @param {Function} next - Express next middleware function
 */
const validateParamCountyId = (req, res, next) => {
  const jwtCountyId = req.countyId;
  const paramCountyId = req.params.countyId || req.params.county_id;

  // If no county_id in params, skip validation
  if (!paramCountyId) {
    return next();
  }

  // Ensure param county_id matches JWT county_id
  if (parseInt(paramCountyId) !== parseInt(jwtCountyId)) {
    logger.warn(`County param mismatch: User ${req.user.userId} (County ${jwtCountyId}) tried to access County ${paramCountyId}`);
    
    return res.status(403).json({
      success: false,
      error: 'Cannot access resources from other counties',
    });
  }

  next();
};

/**
 * Combined middleware that performs all county isolation checks
 * Use this for maximum security on sensitive routes
 */
const fullCountyIsolationCheck = [
  extractCountyFromJWT,
  validateBodyCountyId,
  validateParamCountyId,
];

/**
 * Get county_id from request (after middleware has run)
 * Helper function for use in controllers
 * 
 * @param {Object} req - Express request object
 * @returns {number} County ID
 */
const getCountyIdFromRequest = (req) => {
  if (!req.countyId) {
    throw new Error('County ID not found in request. Ensure county isolation middleware is applied.');
  }
  return req.countyId;
};

/**
 * Verify user belongs to specified county
 * Helper function for additional security checks
 * 
 * @param {Object} req - Express request object
 * @param {number} resourceCountyId - County ID of the resource being accessed
 * @returns {boolean} True if user belongs to the county
 */
const verifyUserCountyAccess = (req, resourceCountyId) => {
  const userCountyId = req.countyId;
  
  if (parseInt(userCountyId) !== parseInt(resourceCountyId)) {
    logger.warn(`County access violation: User ${req.user.userId} (County ${userCountyId}) attempted to access County ${resourceCountyId} resource`);
    return false;
  }
  
  return true;
};

module.exports = {
  extractCountyFromJWT,
  validateBodyCountyId,
  validateParamCountyId,
  fullCountyIsolationCheck,
  getCountyIdFromRequest,
  verifyUserCountyAccess,
};

// Made with Bob
