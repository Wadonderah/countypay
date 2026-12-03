/**
 * Global Error Handler Middleware
 * 
 * Centralized error handling for the Express application.
 * Handles different types of errors and returns appropriate responses.
 */

const logger = require('../config/logger');
const { randomUUID } = require('node:crypto');

const errorCodeForStatus = (statusCode) => ({
  400: 'bad_request',
  401: 'unauthorized',
  403: 'forbidden',
  404: 'not_found',
  409: 'conflict',
  429: 'rate_limited',
  503: 'service_unavailable',
}[statusCode] || (statusCode >= 500 ? 'internal_error' : 'request_error'));

/**
 * Custom API Error class
 */
class ApiError extends Error {
  constructor(statusCode, message, isOperational = true, code = errorCodeForStatus(statusCode), details = null) {
    super(message);
    this.statusCode = statusCode;
    this.isOperational = isOperational;
    this.code = code;
    this.details = details;
    Error.captureStackTrace(this, this.constructor);
  }
}

/**
 * Error handler middleware
 */
const errorHandler = (err, req, res, next) => {
  if (res.headersSent) return next(err);

  let { statusCode, message } = err;
  
  // Default to 500 if no status code
  if (!statusCode) {
    statusCode = 500;
  }
  
  const requestId = req.id || randomUUID();
  const knownOperationalError = err instanceof ApiError;

  // Log safe metadata only; never write stacks, SQL, parameters, tokens, or
  // request URLs/query strings to application logs.
  if (statusCode >= 500) {
    logger.error('Request failed', {
      requestId,
      errorName: err.name,
      errorCode: err.code,
      method: req.method,
      userId: req.user?.userId,
    });
  } else {
    logger.warn('Request rejected', {
      requestId,
      code: err.code || errorCodeForStatus(statusCode),
      statusCode,
      route: req.path,
      method: req.method,
      userId: req.user?.userId,
    });
  }
  
  // Handle specific error types
  if (err.name === 'ValidationError') {
    statusCode = 400;
    message = 'Validation Error';
  } else if (err.name === 'UnauthorizedError' || err.message === 'Invalid token') {
    statusCode = 401;
    message = 'Unauthorized';
  } else if (err.name === 'ForbiddenError') {
    statusCode = 403;
    message = 'Forbidden';
  } else if (err.name === 'NotFoundError') {
    statusCode = 404;
    message = 'Resource not found';
  } else if (err.code === '23505') {
    // PostgreSQL unique violation
    statusCode = 409;
    message = 'Resource already exists';
  } else if (err.code === '23503') {
    // PostgreSQL foreign key violation
    statusCode = 400;
    message = 'Invalid reference';
  } else if (err.code === '23502') {
    // PostgreSQL not null violation
    statusCode = 400;
    message = 'Required field missing';
  } else if (err.code === 'ECONNREFUSED') {
    statusCode = 503;
    message = 'Service unavailable';
  }
  
  // Prepare error response
  if (!knownOperationalError && statusCode >= 500) {
    message = 'An unexpected error occurred';
  }

  const response = {
    success: false,
    error: {
      code: knownOperationalError ? err.code : errorCodeForStatus(statusCode),
      message: message || 'Request failed',
      requestId,
    },
  };

  if (knownOperationalError && err.details != null) response.error.details = err.details;
  
  // Send error response
  res.status(statusCode).json(response);
};

/**
 * Not found handler (404)
 */
const notFoundHandler = (req, res, next) => {
  const error = new ApiError(404, 'Route not found');
  next(error);
};

/**
 * Async handler wrapper to catch errors in async route handlers
 */
const asyncHandler = (fn) => {
  return (req, res, next) => {
    Promise.resolve(fn(req, res, next)).catch(next);
  };
};

module.exports = errorHandler;
module.exports.ApiError = ApiError;
module.exports.notFoundHandler = notFoundHandler;
module.exports.asyncHandler = asyncHandler;

// Made with Bob
