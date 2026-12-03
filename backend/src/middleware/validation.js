/**
 * Request Validation Middleware
 * 
 * Provides validation utilities for request body, query parameters, and URL parameters.
 * Uses a simple validation approach that can be extended with libraries like Joi or express-validator.
 */

const { ApiError } = require('./errorHandler');
const logger = require('../config/logger');

/**
 * Validate required fields in request body
 * @param {Array} requiredFields - Array of required field names
 */
const validateRequiredFields = (requiredFields) => {
  return (req, res, next) => {
    try {
      const missingFields = [];
      
      for (const field of requiredFields) {
        if (req.body[field] === undefined || req.body[field] === null || req.body[field] === '') {
          missingFields.push(field);
        }
      }
      
      if (missingFields.length > 0) {
        throw new ApiError(400, `Missing required fields: ${missingFields.join(', ')}`);
      }
      
      next();
    } catch (error) {
      if (error instanceof ApiError) {
        next(error);
      } else {
        logger.error('Validation middleware error', { code: error.code });
        next(new ApiError(400, 'Validation failed'));
      }
    }
  };
};

/**
 * Validate email format
 */
const validateEmail = (email) => {
  const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
  return emailRegex.test(email);
};

/**
 * Validate phone number (Kenyan format)
 */
const validatePhoneNumber = (phone) => {
  // Accepts: 0712345678, +254712345678, 254712345678, 712345678
  const phoneRegex = /^(\+?254|0)?[17]\d{8}$/;
  return phoneRegex.test(phone.replace(/\s/g, ''));
};

/**
 * Validate email in request body
 */
const validateEmailField = (fieldName = 'email') => {
  return (req, res, next) => {
    try {
      const email = req.body[fieldName];
      
      if (!email) {
        throw new ApiError(400, `${fieldName} is required`);
      }
      
      if (!validateEmail(email)) {
        throw new ApiError(400, `Invalid ${fieldName} format`);
      }
      
      next();
    } catch (error) {
      if (error instanceof ApiError) {
        next(error);
      } else {
        next(new ApiError(400, 'Email validation failed'));
      }
    }
  };
};

/**
 * Validate phone number in request body
 */
const validatePhoneField = (fieldName = 'phone') => {
  return (req, res, next) => {
    try {
      const phone = req.body[fieldName];
      
      if (!phone) {
        throw new ApiError(400, `${fieldName} is required`);
      }
      
      if (!validatePhoneNumber(phone)) {
        throw new ApiError(400, `Invalid ${fieldName} format. Use Kenyan phone number format.`);
      }
      
      next();
    } catch (error) {
      if (error instanceof ApiError) {
        next(error);
      } else {
        next(new ApiError(400, 'Phone validation failed'));
      }
    }
  };
};

/**
 * Validate numeric field
 */
const validateNumericField = (fieldName, options = {}) => {
  return (req, res, next) => {
    try {
      const value = req.body[fieldName];
      
      if (value === undefined || value === null) {
        if (options.required) {
          throw new ApiError(400, `${fieldName} is required`);
        }
        return next();
      }
      
      const numValue = Number(value);
      
      if (isNaN(numValue)) {
        throw new ApiError(400, `${fieldName} must be a number`);
      }
      
      if (options.min !== undefined && numValue < options.min) {
        throw new ApiError(400, `${fieldName} must be at least ${options.min}`);
      }
      
      if (options.max !== undefined && numValue > options.max) {
        throw new ApiError(400, `${fieldName} must be at most ${options.max}`);
      }
      
      if (options.integer && !Number.isInteger(numValue)) {
        throw new ApiError(400, `${fieldName} must be an integer`);
      }
      
      next();
    } catch (error) {
      if (error instanceof ApiError) {
        next(error);
      } else {
        next(new ApiError(400, 'Numeric validation failed'));
      }
    }
  };
};

/**
 * Validate string length
 */
const validateStringLength = (fieldName, minLength, maxLength) => {
  return (req, res, next) => {
    try {
      const value = req.body[fieldName];
      
      if (!value) {
        throw new ApiError(400, `${fieldName} is required`);
      }
      
      if (typeof value !== 'string') {
        throw new ApiError(400, `${fieldName} must be a string`);
      }
      
      if (value.length < minLength) {
        throw new ApiError(400, `${fieldName} must be at least ${minLength} characters`);
      }
      
      if (maxLength && value.length > maxLength) {
        throw new ApiError(400, `${fieldName} must be at most ${maxLength} characters`);
      }
      
      next();
    } catch (error) {
      if (error instanceof ApiError) {
        next(error);
      } else {
        next(new ApiError(400, 'String validation failed'));
      }
    }
  };
};

/**
 * Validate enum value
 */
const validateEnum = (fieldName, allowedValues) => {
  return (req, res, next) => {
    try {
      const value = req.body[fieldName];
      
      if (!value) {
        throw new ApiError(400, `${fieldName} is required`);
      }
      
      if (!allowedValues.includes(value)) {
        throw new ApiError(400, `${fieldName} must be one of: ${allowedValues.join(', ')}`);
      }
      
      next();
    } catch (error) {
      if (error instanceof ApiError) {
        next(error);
      } else {
        next(new ApiError(400, 'Enum validation failed'));
      }
    }
  };
};

/**
 * Validate date format (ISO 8601)
 */
const validateDateField = (fieldName, options = {}) => {
  return (req, res, next) => {
    try {
      const value = req.body[fieldName];
      
      if (!value) {
        if (options.required) {
          throw new ApiError(400, `${fieldName} is required`);
        }
        return next();
      }
      
      const date = new Date(value);
      
      if (isNaN(date.getTime())) {
        throw new ApiError(400, `${fieldName} must be a valid date`);
      }
      
      if (options.future && date <= new Date()) {
        throw new ApiError(400, `${fieldName} must be in the future`);
      }
      
      if (options.past && date >= new Date()) {
        throw new ApiError(400, `${fieldName} must be in the past`);
      }
      
      next();
    } catch (error) {
      if (error instanceof ApiError) {
        next(error);
      } else {
        next(new ApiError(400, 'Date validation failed'));
      }
    }
  };
};

/**
 * Sanitize input by trimming whitespace
 */
const sanitizeInput = (req, res, next) => {
  if (req.body && typeof req.body === 'object') {
    for (const key in req.body) {
      if (typeof req.body[key] === 'string') {
        req.body[key] = req.body[key].trim();
      }
    }
  }
  next();
};

/**
 * Validate pagination parameters
 */
const validatePagination = (req, res, next) => {
  try {
    const page = parseInt(req.query.page) || 1;
    const limit = parseInt(req.query.limit) || 20;
    
    if (page < 1) {
      throw new ApiError(400, 'Page must be at least 1');
    }
    
    if (limit < 1 || limit > 100) {
      throw new ApiError(400, 'Limit must be between 1 and 100');
    }
    
    req.pagination = {
      page,
      limit,
      offset: (page - 1) * limit,
    };
    
    next();
  } catch (error) {
    if (error instanceof ApiError) {
      next(error);
    } else {
      next(new ApiError(400, 'Pagination validation failed'));
    }
  }
};

module.exports = {
  validateRequiredFields,
  validateEmail,
  validatePhoneNumber,
  validateEmailField,
  validatePhoneField,
  validateNumericField,
  validateStringLength,
  validateEnum,
  validateDateField,
  sanitizeInput,
  validatePagination,
};

// Made with Bob
