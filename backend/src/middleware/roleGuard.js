/**
 * Role-Based Access Control (RBAC) Middleware
 * 
 * Restricts access to routes based on user roles.
 * Roles: officer, supervisor, cfo, admin
 */

const { ApiError } = require('./errorHandler');
const logger = require('../config/logger');

// Define role hierarchy (higher number = more permissions)
const ROLE_HIERARCHY = {
  officer: 1,
  supervisor: 2,
  cfo: 3,
  admin: 4,
};

// Valid roles
const VALID_ROLES = Object.keys(ROLE_HIERARCHY);

/**
 * Check if user has required role
 * @param {Array|string} allowedRoles - Single role or array of allowed roles
 */
const requireRole = (allowedRoles) => {
  // Convert single role to array
  const roles = Array.isArray(allowedRoles) ? allowedRoles : [allowedRoles];
  
  return (req, res, next) => {
    try {
      // Ensure user is authenticated
      if (!req.user) {
        throw new ApiError(401, 'Authentication required');
      }
      
      const userRole = req.user.role;
      
      // Validate user role
      if (!userRole || !VALID_ROLES.includes(userRole)) {
        logger.error(`Invalid role for user ${req.user.userId}: ${userRole}`);
        throw new ApiError(403, 'Invalid user role');
      }
      
      // Check if user has one of the allowed roles
      if (!roles.includes(userRole)) {
        logger.warn(`Access denied: User ${req.user.userId} (${userRole}) attempted to access ${req.method} ${req.path} (requires: ${roles.join(', ')})`);
        throw new ApiError(403, `Access denied. Required role: ${roles.join(' or ')}`);
      }
      
      logger.debug(`Role check passed: User ${req.user.userId} (${userRole}) accessing ${req.path}`);
      
      next();
    } catch (error) {
      if (error instanceof ApiError) {
        next(error);
      } else {
        logger.error('Role guard error', { code: error.code });
        next(new ApiError(500, 'Role verification failed'));
      }
    }
  };
};

/**
 * Officer-only access
 */
const requireOfficer = requireRole('officer');

/**
 * Supervisor-only access
 */
const requireSupervisor = requireRole('supervisor');

/**
 * CFO-only access
 */
const requireCFO = requireRole('cfo');
const requireAdmin = requireRole('admin');

/**
 * Officer or Supervisor access
 */
const requireOfficerOrSupervisor = requireRole(['officer', 'supervisor']);

/**
 * Supervisor or CFO access
 */
const requireSupervisorOrCFO = requireRole(['supervisor', 'cfo', 'admin']);

/**
 * Any authenticated user (all roles)
 */
const requireAnyRole = requireRole(VALID_ROLES);

module.exports = {
  requireRole,
  requireOfficer,
  requireSupervisor,
  requireCFO,
  requireAdmin,
  requireOfficerOrSupervisor,
  requireSupervisorOrCFO,
  requireAnyRole,
  ROLE_HIERARCHY,
  VALID_ROLES,
};

// Made with Bob
