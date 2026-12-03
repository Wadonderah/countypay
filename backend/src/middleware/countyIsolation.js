/**
 * County Isolation Middleware
 * 
 * Ensures multi-tenant data isolation by extracting county_id from JWT
 * and attaching it to the request. This is the core security mechanism
 * for preventing cross-county data access.
 */

const { ApiError } = require('./errorHandler');
const logger = require('../config/logger');

/**
 * Extract and validate county_id from authenticated user
 * Must be used after authenticate() middleware
 */
const enforceCountyIsolation = (req, res, next) => {
  try {
    // Ensure user is authenticated
    if (!req.user) {
      throw new ApiError(401, 'Authentication required for county isolation');
    }
    
    // Extract county_id from user token
    const countyId = req.user.countyId;
    
    if (!countyId) {
      logger.error(`County ID missing for user: ${req.user.userId}`);
      throw new ApiError(403, 'County information missing. Please contact administrator.');
    }
    
    // Attach county_id to request for easy access in controllers/models
    req.countyId = countyId;
    
    // Log county access for audit trail
    logger.debug(`County isolation enforced: User ${req.user.userId} accessing County ${countyId}`);
    
    next();
  } catch (error) {
    if (error instanceof ApiError) {
      next(error);
    } else {
      logger.error('County isolation error', { code: error.code });
      next(new ApiError(500, 'County isolation check failed'));
    }
  }
};

/**
 * Validate that request body county_id matches user's county_id
 * Used for POST/PUT requests to prevent users from creating/updating
 * resources in other counties
 */
const validateCountyInBody = (req, res, next) => {
  try {
    const bodyCountyId = req.body.county_id || req.body.countyId;
    
    // If no county_id in body, skip validation (will be added from req.countyId)
    if (!bodyCountyId) {
      return next();
    }
    
    // Ensure body county_id matches user's county_id
    if (parseInt(bodyCountyId) !== parseInt(req.countyId)) {
      logger.warn(`County mismatch attempt: User ${req.user.userId} (County ${req.countyId}) tried to use County ${bodyCountyId}`);
      throw new ApiError(403, 'Cannot create/update resources for other counties');
    }
    
    next();
  } catch (error) {
    if (error instanceof ApiError) {
      next(error);
    } else {
      logger.error('County validation error', { code: error.code });
      next(new ApiError(500, 'County validation failed'));
    }
  }
};

/**
 * Validate that URL parameter county_id matches user's county_id
 * Used for routes like /api/counties/:countyId/...
 */
const validateCountyInParams = (req, res, next) => {
  try {
    const paramCountyId = req.params.countyId || req.params.county_id;
    
    // If no county_id in params, skip validation
    if (!paramCountyId) {
      return next();
    }
    
    // Ensure param county_id matches user's county_id
    if (parseInt(paramCountyId) !== parseInt(req.countyId)) {
      logger.warn(`County param mismatch: User ${req.user.userId} (County ${req.countyId}) tried to access County ${paramCountyId}`);
      throw new ApiError(403, 'Cannot access resources from other counties');
    }
    
    next();
  } catch (error) {
    if (error instanceof ApiError) {
      next(error);
    } else {
      logger.error('County param validation error', { code: error.code });
      next(new ApiError(500, 'County parameter validation failed'));
    }
  }
};

/**
 * Add county_id to query filters
 * Automatically adds WHERE county_id = ? to database queries
 */
const addCountyFilter = (req, res, next) => {
  // Initialize query filters if not exists
  if (!req.queryFilters) {
    req.queryFilters = {};
  }
  
  // Add county_id filter
  req.queryFilters.county_id = req.countyId;
  
  logger.debug(`County filter added: county_id = ${req.countyId}`);
  
  next();
};

/**
 * Combined middleware that enforces all county isolation checks
 * Use this for most protected routes
 */
const fullCountyIsolation = [
  enforceCountyIsolation,
  validateCountyInBody,
  validateCountyInParams,
  addCountyFilter,
];

/**
 * Log county access for audit purposes
 */
const logCountyAccess = (req, res, next) => {
  const logData = {
    userId: req.user?.userId,
    countyId: req.countyId,
    method: req.method,
    timestamp: new Date().toISOString(),
  };
  
  logger.info('County access:', logData);
  
  next();
};

module.exports = {
  enforceCountyIsolation,
  validateCountyInBody,
  validateCountyInParams,
  addCountyFilter,
  fullCountyIsolation,
  logCountyAccess,
};

// Made with Bob
