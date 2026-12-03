const { verifyAccessToken, extractTokenFromHeader } = require('../config/jwt');
const { query } = require('../config/db');
const { ApiError, asyncHandler } = require('./errorHandler');

const loadActivePrincipal = async (decoded) => {
  const result = await query(
    `SELECT id, email, role, county_id, ward_id, is_active, auth_version
     FROM users WHERE id = $1`,
    [decoded.userId]
  );
  const user = result.rows[0];
  if (!user || !user.is_active
      || Number(decoded.authVersion) !== Number(user.auth_version)) {
    throw new ApiError(401, 'Session is no longer valid');
  }
  return {
    userId: user.id,
    email: user.email,
    role: user.role,
    countyId: user.county_id,
    wardId: user.ward_id,
    authVersion: user.auth_version,
  };
};

const authenticate = asyncHandler(async (req, res, next) => {
  const token = extractTokenFromHeader(req.headers.authorization);
  if (!token) throw new ApiError(401, 'Authentication token required');

  let decoded;
  try {
    decoded = verifyAccessToken(token);
  } catch (error) {
    throw new ApiError(401, error.message === 'Token expired'
      ? 'Token expired. Please refresh your token.'
      : 'Invalid authentication token');
  }

  // Resolve the principal on every request so deactivation and role/ward
  // changes take effect immediately instead of waiting for JWT expiry.
  req.user = await loadActivePrincipal(decoded);
  next();
});

const optionalAuthenticate = asyncHandler(async (req, res, next) => {
  const authorization = req.headers.authorization;
  if (!authorization) return next();

  const token = extractTokenFromHeader(authorization);
  if (!token) throw new ApiError(401, 'Invalid authentication token');

  let decoded;
  try {
    decoded = verifyAccessToken(token);
  } catch {
    throw new ApiError(401, 'Invalid authentication token');
  }
  req.user = await loadActivePrincipal(decoded);
  next();
});

const requireAuth = (req, res, next) => {
  if (!req.user) return next(new ApiError(401, 'Authentication required'));
  next();
};

const verifyCountyAccess = (resourceCountyId) => (req, res, next) => {
  if (!req.user) return next(new ApiError(401, 'Authentication required'));
  if (String(req.user.countyId) !== String(resourceCountyId)) {
    return next(new ApiError(403, 'Access denied'));
  }
  next();
};

module.exports = {
  authenticate,
  optionalAuthenticate,
  requireAuth,
  verifyCountyAccess,
};
