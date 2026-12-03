const axios = require('axios');
const logger = require('../config/logger');
const mpesaConfig = require('../config/mpesa');

/**
 * M-Pesa Daraja API Service
 * Handles STK Push and transaction query operations
 */
class MpesaService {
  constructor() {
    this.consumerKey = mpesaConfig.consumerKey;
    this.consumerSecret = mpesaConfig.consumerSecret;
    this.passkey = mpesaConfig.passkey;
    this.shortcode = mpesaConfig.shortcode;
    this.environment = mpesaConfig.environment;
    this.callbackUrl = mpesaConfig.callbackUrl;
    
    // API URLs based on environment
    this.baseUrl = this.environment === 'production'
      ? 'https://api.safaricom.co.ke'
      : 'https://sandbox.safaricom.co.ke';
    
    this.accessToken = null;
    this.tokenExpiry = null;
  }

  /**
   * Get OAuth access token from M-Pesa
   * Caches token until expiry
   */
  async getAccessToken() {
    try {
      // Return cached token if still valid
      if (this.accessToken && this.tokenExpiry && Date.now() < this.tokenExpiry) {
        return this.accessToken;
      }

      const auth = Buffer.from(`${this.consumerKey}:${this.consumerSecret}`).toString('base64');
      
      const response = await axios.get(
        `${this.baseUrl}/oauth/v1/generate?grant_type=client_credentials`,
        {
          headers: {
            Authorization: `Basic ${auth}`
          }
        }
      );

      this.accessToken = response.data.access_token;
      // Token expires in 3599 seconds, cache for 3500 seconds to be safe
      this.tokenExpiry = Date.now() + (3500 * 1000);

      logger.info('M-Pesa access token obtained successfully');
      return this.accessToken;
    } catch (error) {
      logger.error('Failed to get M-Pesa access token', { code: error.code });
      throw new Error('Failed to authenticate with M-Pesa API', { cause: error });
    }
  }

  /**
   * Generate password for STK Push
   * Password = Base64(Shortcode + Passkey + Timestamp)
   */
  generatePassword(timestamp) {
    const data = `${this.shortcode}${this.passkey}${timestamp}`;
    return Buffer.from(data).toString('base64');
  }

  /**
   * Generate timestamp in format YYYYMMDDHHmmss
   */
  generateTimestamp() {
    const date = new Date();
    const year = date.getFullYear();
    const month = String(date.getMonth() + 1).padStart(2, '0');
    const day = String(date.getDate()).padStart(2, '0');
    const hours = String(date.getHours()).padStart(2, '0');
    const minutes = String(date.getMinutes()).padStart(2, '0');
    const seconds = String(date.getSeconds()).padStart(2, '0');
    
    return `${year}${month}${day}${hours}${minutes}${seconds}`;
  }

  /**
   * Format phone number to M-Pesa format (254XXXXXXXXX)
   */
  formatPhoneNumber(phone) {
    // Remove any spaces, dashes, or plus signs
    let cleaned = phone.replace(/[\s\-+]/g, '');
    
    // If starts with 0, replace with 254
    if (cleaned.startsWith('0')) {
      cleaned = '254' + cleaned.substring(1);
    }
    
    // If doesn't start with 254, add it
    if (!cleaned.startsWith('254')) {
      cleaned = '254' + cleaned;
    }
    
    // Validate length (should be 12 digits: 254XXXXXXXXX)
    if (cleaned.length !== 12) {
      throw new Error('Invalid phone number format');
    }
    
    return cleaned;
  }

  /**
   * Initiate STK Push payment request
   * @param {Object} params - Payment parameters
   * @param {string} params.phone_number - Customer phone number
   * @param {number} params.amount - Amount to charge
   * @param {string} params.account_reference - Transaction reference
   * @param {string} params.transaction_desc - Transaction description
   * @returns {Object} M-Pesa response with CheckoutRequestID
   */
  async initiateSTKPush({ phone_number, amount, account_reference, transaction_desc }) {
    try {
      // Validate inputs
      if (!phone_number || !amount || !account_reference) {
        throw new Error('Missing required parameters');
      }

      if (amount < 1) {
        throw new Error('Amount must be at least 1 KES');
      }

      // Format phone number
      const formattedPhone = this.formatPhoneNumber(phone_number);
      
      // Get access token
      const accessToken = await this.getAccessToken();
      
      // Generate timestamp and password
      const timestamp = this.generateTimestamp();
      const password = this.generatePassword(timestamp);

      // Prepare request payload
      const payload = {
        BusinessShortCode: this.shortcode,
        Password: password,
        Timestamp: timestamp,
        TransactionType: 'CustomerPayBillOnline',
        Amount: Math.round(amount), // Ensure integer
        PartyA: formattedPhone,
        PartyB: this.shortcode,
        PhoneNumber: formattedPhone,
        CallBackURL: this.callbackUrl,
        AccountReference: account_reference,
        TransactionDesc: transaction_desc || 'Payment'
      };

      logger.info('Initiating M-Pesa STK Push', {
        phoneSuffix: formattedPhone.slice(-4),
        amount,
        reference: account_reference
      });

      // Make API request
      const response = await axios.post(
        `${this.baseUrl}/mpesa/stkpush/v1/processrequest`,
        payload,
        {
          headers: {
            Authorization: `Bearer ${accessToken}`,
            'Content-Type': 'application/json'
          },
          timeout: 30000 // 30 seconds timeout
        }
      );

      // Check response
      if (response.data.ResponseCode === '0') {
        logger.info('STK Push initiated successfully', {
          CheckoutRequestID: response.data.CheckoutRequestID,
          MerchantRequestID: response.data.MerchantRequestID
        });

        return {
          success: true,
          CheckoutRequestID: response.data.CheckoutRequestID,
          MerchantRequestID: response.data.MerchantRequestID,
          ResponseCode: response.data.ResponseCode,
          ResponseDescription: response.data.ResponseDescription,
          CustomerMessage: response.data.CustomerMessage
        };
      } else {
        throw new Error(response.data.ResponseDescription || 'STK Push failed');
      }
    } catch (error) {
      logger.error('STK Push failed', { code: error.code, amount });

      // Handle specific error cases
      if (error.response?.data?.errorCode === '400.002.02') {
        throw new Error('Invalid phone number', { cause: error });
      } else if (error.response?.data?.errorCode === '500.001.1001') {
        throw new Error('Unable to lock subscriber. Please try again.', { cause: error });
      } else if (error.code === 'ECONNABORTED') {
        throw new Error('Request timeout. Please try again.', { cause: error });
      }

      throw error;
    }
  }

  /**
   * Query STK Push transaction status
   * @param {string} checkoutRequestId - CheckoutRequestID from STK Push
   * @returns {Object} Transaction status
   */
  async queryTransactionStatus(checkoutRequestId) {
    try {
      if (!checkoutRequestId) {
        throw new Error('CheckoutRequestID is required');
      }

      // Get access token
      const accessToken = await this.getAccessToken();
      
      // Generate timestamp and password
      const timestamp = this.generateTimestamp();
      const password = this.generatePassword(timestamp);

      // Prepare request payload
      const payload = {
        BusinessShortCode: this.shortcode,
        Password: password,
        Timestamp: timestamp,
        CheckoutRequestID: checkoutRequestId
      };

      logger.info('Querying M-Pesa transaction status', {
        CheckoutRequestID: checkoutRequestId
      });

      // Make API request
      const response = await axios.post(
        `${this.baseUrl}/mpesa/stkpushquery/v1/query`,
        payload,
        {
          headers: {
            Authorization: `Bearer ${accessToken}`,
            'Content-Type': 'application/json'
          },
          timeout: 30000
        }
      );

      logger.info('Transaction status query result', {
        CheckoutRequestID: checkoutRequestId,
        ResultCode: response.data.ResultCode,
        ResultDesc: response.data.ResultDesc
      });

      return {
        success: true,
        ResultCode: response.data.ResultCode,
        ResultDesc: response.data.ResultDesc,
        ResponseCode: response.data.ResponseCode
      };
    } catch (error) {
      logger.error('Transaction status query failed', {
        code: error.code,
        CheckoutRequestID: checkoutRequestId
      });

      throw error;
    }
  }

  /**
   * Parse M-Pesa result code to human-readable message
   * @param {string} resultCode - M-Pesa result code
   * @returns {Object} Status and message
   */
  parseResultCode(resultCode) {
    const code = String(resultCode);
    
    const resultCodes = {
      '0': { status: 'completed', message: 'Payment successful' },
      '1': { status: 'failed', message: 'Insufficient balance' },
      '1032': { status: 'cancelled', message: 'Payment cancelled by user' },
      '1037': { status: 'timeout', message: 'Payment timeout - no PIN entered' },
      '2001': { status: 'failed', message: 'Invalid initiator information' },
    };

    return resultCodes[code] || { 
      status: 'failed', 
      message: `Payment failed with code ${code}` 
    };
  }

  /**
   * Validate M-Pesa callback data
   * @param {Object} callbackData - Callback data from M-Pesa
   * @returns {boolean} True if valid
   */
  validateCallback(callbackData) {
    try {
      if (!callbackData || !callbackData.Body || !callbackData.Body.stkCallback) {
        return false;
      }

      const callback = callbackData.Body.stkCallback;
      
      // Check required fields
      if (!callback.MerchantRequestID || !callback.CheckoutRequestID) {
        return false;
      }

      return true;
    } catch (error) {
      logger.error('Callback validation failed', { error: error.message });
      return false;
    }
  }

  /**
   * Extract payment details from callback metadata
   * @param {Array} metadata - CallbackMetadata items
   * @returns {Object} Extracted payment details
   */
  extractCallbackMetadata(metadata) {
    const details = {};
    
    if (!metadata || !Array.isArray(metadata)) {
      return details;
    }

    metadata.forEach(item => {
      switch (item.Name) {
        case 'Amount':
          details.amount = item.Value;
          break;
        case 'MpesaReceiptNumber':
          details.mpesa_receipt = item.Value;
          break;
        case 'TransactionDate':
          details.transaction_date = item.Value;
          break;
        case 'PhoneNumber':
          details.phone_number = item.Value;
          break;
      }
    });

    return details;
  }
}

// Export singleton instance
module.exports = new MpesaService();

// Made with Bob
