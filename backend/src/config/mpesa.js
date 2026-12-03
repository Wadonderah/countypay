/**
 * M-Pesa Daraja API Configuration
 * 
 * Configuration for M-Pesa payment integration using Safaricom's Daraja API.
 * Supports both sandbox and production environments.
 */

const logger = require('./logger');

// M-Pesa environment
const environment = process.env.MPESA_ENV || 'sandbox';
const isSandbox = environment === 'sandbox';

// M-Pesa configuration
const config = {
  // Environment
  environment,
  isSandbox,
  
  // API Credentials
  consumerKey: process.env.MPESA_CONSUMER_KEY || '',
  consumerSecret: process.env.MPESA_CONSUMER_SECRET || '',
  
  // Business Details
  businessShortCode: process.env.MPESA_SHORTCODE || '174379',
  passkey: process.env.MPESA_PASSKEY || '',
  
  // API URLs
  baseUrl: isSandbox 
    ? 'https://sandbox.safaricom.co.ke' 
    : 'https://api.safaricom.co.ke',
  
  // Callback URLs
  callbackUrl: process.env.MPESA_CALLBACK_URL || 'https://your-domain.com/api/mpesa/callback',
  timeoutUrl: process.env.MPESA_TIMEOUT_URL || 'https://your-domain.com/api/mpesa/timeout',
  
  // Transaction settings
  transactionType: 'CustomerPayBillOnline',
  accountReference: 'CountyPay',
  transactionDesc: 'County Revenue Payment',
  
  // Timeout settings
  timeout: parseInt(process.env.MPESA_TIMEOUT || '30000', 10), // 30 seconds
};

// API Endpoints
const endpoints = {
  oauth: '/oauth/v1/generate?grant_type=client_credentials',
  stkPush: '/mpesa/stkpush/v1/processrequest',
  stkQuery: '/mpesa/stkpushquery/v1/query',
  b2c: '/mpesa/b2c/v1/paymentrequest',
  accountBalance: '/mpesa/accountbalance/v1/query',
  transactionStatus: '/mpesa/transactionstatus/v1/query',
  reversal: '/mpesa/reversal/v1/request',
};

/**
 * Get full API endpoint URL
 * @param {string} endpoint - Endpoint key
 * @returns {string} Full URL
 */
const getEndpointUrl = (endpoint) => {
  if (!endpoints[endpoint]) {
    throw new Error(`Unknown M-Pesa endpoint: ${endpoint}`);
  }
  return `${config.baseUrl}${endpoints[endpoint]}`;
};

/**
 * Generate M-Pesa password for STK push
 * @param {string} timestamp - Timestamp in format YYYYMMDDHHmmss
 * @returns {string} Base64 encoded password
 */
const generatePassword = (timestamp) => {
  const password = `${config.businessShortCode}${config.passkey}${timestamp}`;
  return Buffer.from(password).toString('base64');
};

/**
 * Generate timestamp in M-Pesa format
 * @returns {string} Timestamp in format YYYYMMDDHHmmss
 */
const generateTimestamp = () => {
  const date = new Date();
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, '0');
  const day = String(date.getDate()).padStart(2, '0');
  const hours = String(date.getHours()).padStart(2, '0');
  const minutes = String(date.getMinutes()).padStart(2, '0');
  const seconds = String(date.getSeconds()).padStart(2, '0');
  
  return `${year}${month}${day}${hours}${minutes}${seconds}`;
};

/**
 * Format phone number to M-Pesa format (254XXXXXXXXX)
 * @param {string} phone - Phone number in various formats
 * @returns {string} Formatted phone number
 */
const formatPhoneNumber = (phone) => {
  // Remove all non-digit characters
  let cleaned = phone.replace(/\D/g, '');
  
  // Handle different formats
  if (cleaned.startsWith('254')) {
    return cleaned;
  } else if (cleaned.startsWith('0')) {
    return '254' + cleaned.substring(1);
  } else if (cleaned.startsWith('7') || cleaned.startsWith('1')) {
    return '254' + cleaned;
  }
  
  throw new Error('Invalid phone number format');
};

/**
 * Validate M-Pesa configuration
 * @returns {boolean} True if configuration is valid
 */
const validateConfig = () => {
  const required = [
    'consumerKey',
    'consumerSecret',
    'businessShortCode',
    'passkey',
    'callbackUrl',
  ];
  
  const missing = required.filter(key => !config[key]);
  
  if (missing.length > 0) {
    logger.error(`Missing M-Pesa configuration: ${missing.join(', ')}`);
    return false;
  }
  
  return true;
};

// Log configuration on startup (without sensitive data)
logger.info('M-Pesa Configuration:');
logger.info(`Environment: ${config.environment}`);
logger.info(`Business Short Code: ${config.businessShortCode}`);
logger.info(`Base URL: ${config.baseUrl}`);
logger.info(`Callback URL: ${config.callbackUrl}`);

// Validate configuration
if (!validateConfig()) {
  logger.warn('⚠️  M-Pesa configuration is incomplete. Payment features may not work.');
}

module.exports = {
  config,
  endpoints,
  getEndpointUrl,
  generatePassword,
  generateTimestamp,
  formatPhoneNumber,
  validateConfig,
};

// Made with Bob
