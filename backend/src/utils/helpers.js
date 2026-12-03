const crypto = require('crypto');

/**
 * Common Helper Functions
 * Utility functions used across the application
 */

/**
 * Generate unique transaction reference
 * Format: TXN-YYYYMMDD-XXXXX
 * @returns {string} Transaction reference
 */
function generateTransactionRef() {
  const date = new Date();
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, '0');
  const day = String(date.getDate()).padStart(2, '0');
  const random = Math.floor(10000 + Math.random() * 90000); // 5 digit random number
  
  return `TXN-${year}${month}${day}-${random}`;
}

/**
 * Generate unique receipt number
 * Format: RCP-YYYYMMDD-XXXXX
 * @returns {string} Receipt number
 */
function generateReceiptNumber() {
  const date = new Date();
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, '0');
  const day = String(date.getDate()).padStart(2, '0');
  const random = Math.floor(10000 + Math.random() + 90000);
  
  return `RCP-${year}${month}${day}-${random}`;
}

/**
 * Generate random string
 * @param {number} length - Length of string
 * @returns {string} Random string
 */
function generateRandomString(length = 32) {
  return crypto.randomBytes(length).toString('hex').substring(0, length);
}

/**
 * Hash password using crypto
 * @param {string} password - Plain text password
 * @returns {string} Hashed password
 */
function hashPassword(password) {
  const salt = crypto.randomBytes(16).toString('hex');
  const hash = crypto.pbkdf2Sync(password, salt, 1000, 64, 'sha512').toString('hex');
  return `${salt}:${hash}`;
}

/**
 * Verify password against hash
 * @param {string} password - Plain text password
 * @param {string} hashedPassword - Hashed password (salt:hash)
 * @returns {boolean} True if password matches
 */
function verifyPassword(password, hashedPassword) {
  const [salt, hash] = hashedPassword.split(':');
  const verifyHash = crypto.pbkdf2Sync(password, salt, 1000, 64, 'sha512').toString('hex');
  return hash === verifyHash;
}

/**
 * Format phone number to Kenyan format (254XXXXXXXXX)
 * @param {string} phone - Phone number
 * @returns {string} Formatted phone number
 */
function formatPhoneNumber(phone) {
  if (!phone) return null;
  
  // Remove spaces, dashes, and plus signs
  let cleaned = phone.replace(/[\s\-+]/g, '');
  
  // If starts with 0, replace with 254
  if (cleaned.startsWith('0')) {
    cleaned = '254' + cleaned.substring(1);
  }
  
  // If doesn't start with 254, add it
  if (!cleaned.startsWith('254')) {
    cleaned = '254' + cleaned;
  }
  
  return cleaned;
}

/**
 * Validate Kenyan phone number
 * @param {string} phone - Phone number
 * @returns {boolean} True if valid
 */
function isValidPhoneNumber(phone) {
  if (!phone) return false;
  
  const formatted = formatPhoneNumber(phone);
  // Kenyan numbers: 254 + 9 digits (7XX or 1XX)
  return /^254[17]\d{8}$/.test(formatted);
}

/**
 * Format currency amount
 * @param {number} amount - Amount
 * @param {string} currency - Currency code (default: KES)
 * @returns {string} Formatted amount
 */
function formatCurrency(amount, currency = 'KES') {
  return `${currency} ${amount.toFixed(2).replace(/\B(?=(\d{3})+(?!\d))/g, ',')}`;
}

/**
 * Parse currency string to number
 * @param {string} currencyString - Currency string
 * @returns {number} Amount
 */
function parseCurrency(currencyString) {
  if (typeof currencyString === 'number') return currencyString;
  return parseFloat(currencyString.replace(/[^0-9.-]+/g, ''));
}

/**
 * Format date to ISO string
 * @param {Date|string} date - Date
 * @returns {string} ISO date string
 */
function formatDate(date) {
  return new Date(date).toISOString();
}

/**
 * Format date to readable string
 * @param {Date|string} date - Date
 * @param {string} format - Format (short, long, time)
 * @returns {string} Formatted date
 */
function formatDateReadable(date, format = 'long') {
  const d = new Date(date);
  
  if (format === 'short') {
    return d.toLocaleDateString('en-KE');
  } else if (format === 'time') {
    return d.toLocaleTimeString('en-KE');
  } else {
    return d.toLocaleString('en-KE');
  }
}

/**
 * Calculate date difference in days
 * @param {Date|string} date1 - First date
 * @param {Date|string} date2 - Second date
 * @returns {number} Difference in days
 */
function dateDiffInDays(date1, date2) {
  const d1 = new Date(date1);
  const d2 = new Date(date2);
  const diffTime = Math.abs(d2 - d1);
  return Math.ceil(diffTime / (1000 * 60 * 60 * 24));
}

/**
 * Check if date is within range
 * @param {Date|string} date - Date to check
 * @param {number} days - Number of days
 * @returns {boolean} True if within range
 */
function isWithinDays(date, days) {
  const diff = dateDiffInDays(new Date(), date);
  return diff <= days;
}

/**
 * Sanitize string for database
 * @param {string} str - String to sanitize
 * @returns {string} Sanitized string
 */
function sanitizeString(str) {
  if (!str) return '';
  return str.trim().replace(/[<>]/g, '');
}

/**
 * Validate email format
 * @param {string} email - Email address
 * @returns {boolean} True if valid
 */
function isValidEmail(email) {
  const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
  return emailRegex.test(email);
}

/**
 * Generate pagination metadata
 * @param {number} total - Total items
 * @param {number} page - Current page
 * @param {number} limit - Items per page
 * @returns {Object} Pagination metadata
 */
function getPaginationMeta(total, page, limit) {
  const totalPages = Math.ceil(total / limit);
  
  return {
    total,
    page,
    limit,
    total_pages: totalPages,
    has_next: page < totalPages,
    has_prev: page > 1
  };
}

/**
 * Calculate pagination offset
 * @param {number} page - Page number
 * @param {number} limit - Items per page
 * @returns {number} Offset
 */
function getPaginationOffset(page, limit) {
  return (page - 1) * limit;
}

/**
 * Sleep for specified milliseconds
 * @param {number} ms - Milliseconds
 * @returns {Promise} Promise that resolves after delay
 */
function sleep(ms) {
  return new Promise(resolve => setTimeout(resolve, ms));
}

/**
 * Retry function with exponential backoff
 * @param {Function} fn - Function to retry
 * @param {number} maxRetries - Maximum retries
 * @param {number} delay - Initial delay in ms
 * @returns {Promise} Result of function
 */
async function retryWithBackoff(fn, maxRetries = 3, delay = 1000) {
  for (let i = 0; i < maxRetries; i++) {
    try {
      return await fn();
    } catch (error) {
      if (i === maxRetries - 1) throw error;
      await sleep(delay * Math.pow(2, i));
    }
  }
}

/**
 * Deep clone object
 * @param {Object} obj - Object to clone
 * @returns {Object} Cloned object
 */
function deepClone(obj) {
  return JSON.parse(JSON.stringify(obj));
}

/**
 * Remove null/undefined values from object
 * @param {Object} obj - Object to clean
 * @returns {Object} Cleaned object
 */
function removeNullValues(obj) {
  return Object.fromEntries(
    Object.entries(obj).filter(([_, v]) => v != null)
  );
}

/**
 * Group array by key
 * @param {Array} array - Array to group
 * @param {string} key - Key to group by
 * @returns {Object} Grouped object
 */
function groupBy(array, key) {
  return array.reduce((result, item) => {
    const group = item[key];
    if (!result[group]) {
      result[group] = [];
    }
    result[group].push(item);
    return result;
  }, {});
}

/**
 * Calculate percentage
 * @param {number} value - Value
 * @param {number} total - Total
 * @param {number} decimals - Decimal places
 * @returns {number} Percentage
 */
function calculatePercentage(value, total, decimals = 2) {
  if (total === 0) return 0;
  return parseFloat(((value / total) * 100).toFixed(decimals));
}

/**
 * Round to nearest value
 * @param {number} value - Value to round
 * @param {number} nearest - Round to nearest (e.g., 5, 10, 50)
 * @returns {number} Rounded value
 */
function roundToNearest(value, nearest = 1) {
  return Math.round(value / nearest) * nearest;
}

/**
 * Generate UUID v4
 * @returns {string} UUID
 */
function generateUUID() {
  return crypto.randomUUID();
}

/**
 * Mask sensitive data
 * @param {string} data - Data to mask
 * @param {number} visibleChars - Number of visible characters at start/end
 * @returns {string} Masked data
 */
function maskSensitiveData(data, visibleChars = 4) {
  if (!data || data.length <= visibleChars * 2) return data;
  
  const start = data.substring(0, visibleChars);
  const end = data.substring(data.length - visibleChars);
  const masked = '*'.repeat(data.length - visibleChars * 2);
  
  return `${start}${masked}${end}`;
}

/**
 * Truncate string
 * @param {string} str - String to truncate
 * @param {number} length - Maximum length
 * @param {string} suffix - Suffix to add (default: ...)
 * @returns {string} Truncated string
 */
function truncateString(str, length, suffix = '...') {
  if (!str || str.length <= length) return str;
  return str.substring(0, length) + suffix;
}

/**
 * Convert string to slug
 * @param {string} str - String to convert
 * @returns {string} Slug
 */
function slugify(str) {
  return str
    .toLowerCase()
    .trim()
    .replace(/[^\w\s-]/g, '')
    .replace(/[\s_-]+/g, '-')
    .replace(/^-+|-+$/g, '');
}

/**
 * Check if object is empty
 * @param {Object} obj - Object to check
 * @returns {boolean} True if empty
 */
function isEmpty(obj) {
  return Object.keys(obj).length === 0;
}

/**
 * Get error message from error object
 * @param {Error} error - Error object
 * @returns {string} Error message
 */
function getErrorMessage(error) {
  if (typeof error === 'string') return error;
  if (error.message) return error.message;
  return 'An unknown error occurred';
}

/**
 * Validate required fields in object
 * @param {Object} obj - Object to validate
 * @param {Array} requiredFields - Array of required field names
 * @returns {Object} Validation result {valid: boolean, missing: Array}
 */
function validateRequiredFields(obj, requiredFields) {
  const missing = requiredFields.filter(field => !obj[field]);
  
  return {
    valid: missing.length === 0,
    missing
  };
}

module.exports = {
  generateTransactionRef,
  generateReceiptNumber,
  generateRandomString,
  generateUUID,
  hashPassword,
  verifyPassword,
  formatPhoneNumber,
  isValidPhoneNumber,
  formatCurrency,
  parseCurrency,
  formatDate,
  formatDateReadable,
  dateDiffInDays,
  isWithinDays,
  sanitizeString,
  isValidEmail,
  getPaginationMeta,
  getPaginationOffset,
  sleep,
  retryWithBackoff,
  deepClone,
  removeNullValues,
  groupBy,
  calculatePercentage,
  roundToNearest,
  maskSensitiveData,
  truncateString,
  slugify,
  isEmpty,
  getErrorMessage,
  validateRequiredFields
};

// Made with Bob
