/**
 * JWT Configuration
 * 
 * Handles JWT token generation, verification, and refresh token management
 * for the multi-tenant authentication system.
 */

const jwt = require('jsonwebtoken');
const logger = require('./logger');

// JWT configuration
const config = {
  accessTokenSecret: process.env.JWT_ACCESS_SECRET,
  accessTokenExpiry: process.env.JWT_ACCESS_EXPIRY || '15m', // 15 minutes
  issuer: process.env.JWT_ISSUER || 'countypay-api',
  audience: process.env.JWT_AUDIENCE || 'countypay-app',
};

/**
 * Generate access token with user data and county_id
 * @param {Object} payload - User data to encode in token
 * @returns {string} JWT access token
 */
const generateAccessToken = (payload) => {
  try {
    const token = jwt.sign(
      {
        sub: String(payload.userId),
        userId: payload.userId,
        authVersion: Number(payload.authVersion || 0),
      },
      config.accessTokenSecret,
      {
        expiresIn: config.accessTokenExpiry,
        issuer: config.issuer,
        audience: config.audience,
      }
    );
    
    logger.debug(`Access token generated for user: ${payload.userId}`);
    return token;
  } catch (error) {
    logger.error('Access token generation failed', { code: error.code });
    throw new Error('Failed to generate access token', { cause: error });
  }
};

/**
 * Verify access token
 * @param {string} token - JWT token to verify
 * @returns {Object} Decoded token payload
 */
const verifyAccessToken = (token) => {
  try {
    const decoded = jwt.verify(token, config.accessTokenSecret, {
      issuer: config.issuer,
      audience: config.audience,
    });
    
    return decoded;
  } catch (error) {
    if (error.name === 'TokenExpiredError') {
      logger.debug('Access token expired');
      throw new Error('Token expired', { cause: error });
    } else if (error.name === 'JsonWebTokenError') {
      logger.warn('Invalid access token');
      throw new Error('Invalid token', { cause: error });
    } else {
      logger.error('Access token verification failed', { code: error.code });
      throw new Error('Token verification failed', { cause: error });
    }
  }
};

/**
 * Decode token without verification (for debugging)
 * @param {string} token - JWT token to decode
 * @returns {Object} Decoded token payload
 */
const decodeToken = (token) => {
  try {
    return jwt.decode(token);
  } catch (error) {
    logger.error('Access token decoding failed', { code: error.code });
    return null;
  }
};

/**
 * Extract token from Authorization header
 * @param {string} authHeader - Authorization header value
 * @returns {string|null} Extracted token or null
 */
const extractTokenFromHeader = (authHeader) => {
  if (!authHeader) {
    return null;
  }
  
  const parts = authHeader.split(' ');
  if (parts.length !== 2 || parts[0] !== 'Bearer') {
    return null;
  }
  
  return parts[1];
};

module.exports = {
  config,
  generateAccessToken,
  verifyAccessToken,
  decodeToken,
  extractTokenFromHeader,
};

// Made with Bob
