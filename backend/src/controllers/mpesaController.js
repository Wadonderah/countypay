const mpesaService = require('../payment/mpesa_service');
const callbackHandler = require('../payment/callback_handler');
const Transaction = require('../models/Transaction');
const logger = require('../config/logger');

/**
 * M-Pesa Payment Controller
 * Handles M-Pesa payment requests and callbacks
 */

/**
 * Initiate STK Push payment
 * POST /api/mpesa/stk-push
 */
exports.initiateSTKPush = async (req, res) => {
  try {
    const { transaction_id, phone_number, amount, account_reference, transaction_desc } = req.body;
    const countyId = req.user.county_id;

    // Validate required fields
    if (!transaction_id || !phone_number || !amount) {
      return res.status(400).json({
        success: false,
        message: 'Missing required fields: transaction_id, phone_number, amount'
      });
    }

    // Verify transaction exists and belongs to user's county
    const transaction = await Transaction.findById(transaction_id);

    if (!transaction) {
      return res.status(404).json({
        success: false,
        message: 'Transaction not found'
      });
    }

    // County isolation check
    if (transaction.county_id !== countyId) {
      logger.warn('County isolation violation in STK push', {
        user_county: countyId,
        transaction_county: transaction.county_id,
        user_id: req.user.id
      });

      return res.status(403).json({
        success: false,
        message: 'Access denied'
      });
    }

    // Check if transaction is in valid state
    if (transaction.status !== 'pending') {
      return res.status(400).json({
        success: false,
        message: `Transaction is already ${transaction.status}`
      });
    }

    // Verify amount matches
    if (Math.abs(transaction.amount - amount) > 0.01) {
      return res.status(400).json({
        success: false,
        message: 'Amount mismatch'
      });
    }

    logger.info('Initiating STK push', {
      transaction_id,
      phone_number,
      amount,
      county_id: countyId,
      user_id: req.user.id
    });

    // Initiate STK push
    const result = await mpesaService.initiateSTKPush({
      phone_number,
      amount,
      account_reference: account_reference || transaction.transaction_ref,
      transaction_desc: transaction_desc || `Payment for ${transaction.service_name}`
    });

    // Update transaction with checkout request ID
    await Transaction.update(transaction_id, {
      mpesa_checkout_request_id: result.CheckoutRequestID,
      mpesa_merchant_request_id: result.MerchantRequestID,
      payment_phone: phone_number,
      updated_at: new Date()
    });

    logger.info('STK push initiated successfully', {
      transaction_id,
      CheckoutRequestID: result.CheckoutRequestID
    });

    res.json({
      success: true,
      message: 'STK push sent successfully. Please check your phone.',
      data: {
        transaction_id,
        CheckoutRequestID: result.CheckoutRequestID,
        MerchantRequestID: result.MerchantRequestID,
        CustomerMessage: result.CustomerMessage
      }
    });
  } catch (error) {
    logger.error('STK push initiation failed', {
      error: error.message,
      stack: error.stack,
      body: req.body
    });

    res.status(500).json({
      success: false,
      message: error.message || 'Failed to initiate payment'
    });
  }
};

/**
 * Handle M-Pesa callback
 * POST /api/mpesa/callback
 */
exports.handleCallback = async (req, res) => {
  try {
    const callbackData = req.body;
    const ipAddress = req.ip || req.connection.remoteAddress;

    logger.info('M-Pesa callback received', {
      ip: ipAddress,
      timestamp: new Date()
    });

    // Log callback for audit
    await callbackHandler.logCallback(callbackData, ipAddress);

    // Validate callback IP (security)
    if (!callbackHandler.validateCallbackIP(ipAddress)) {
      logger.warn('Invalid callback IP address', {
        ip: ipAddress,
        callback: callbackData
      });

      // Still return 200 to avoid M-Pesa retries
      return res.json({
        ResultCode: 0,
        ResultDesc: 'Accepted'
      });
    }

    // Process callback
    const result = await callbackHandler.processSTKCallback(callbackData);

    logger.info('Callback processed', {
      success: result.success,
      transaction_id: result.transaction_id
    });

    // Always return success to M-Pesa
    res.json({
      ResultCode: 0,
      ResultDesc: 'Accepted'
    });
  } catch (error) {
    logger.error('Callback handling error', {
      error: error.message,
      stack: error.stack,
      body: req.body
    });

    // Still return success to avoid retries
    res.json({
      ResultCode: 0,
      ResultDesc: 'Accepted'
    });
  }
};

/**
 * Query transaction status
 * GET /api/mpesa/query/:checkoutRequestId
 */
exports.queryTransactionStatus = async (req, res) => {
  try {
    const { checkoutRequestId } = req.params;
    const countyId = req.user.county_id;

    if (!checkoutRequestId) {
      return res.status(400).json({
        success: false,
        message: 'CheckoutRequestID is required'
      });
    }

    // Find transaction
    const transaction = await Transaction.findByCheckoutRequestId(checkoutRequestId);

    if (!transaction) {
      return res.status(404).json({
        success: false,
        message: 'Transaction not found'
      });
    }

    // County isolation check
    if (transaction.county_id !== countyId) {
      logger.warn('County isolation violation in status query', {
        user_county: countyId,
        transaction_county: transaction.county_id,
        user_id: req.user.id
      });

      return res.status(403).json({
        success: false,
        message: 'Access denied'
      });
    }

    logger.info('Querying transaction status', {
      checkoutRequestId,
      transaction_id: transaction.id
    });

    // Query M-Pesa
    const result = await mpesaService.queryTransactionStatus(checkoutRequestId);

    // Parse result
    const { status, message } = mpesaService.parseResultCode(result.ResultCode);

    // Update transaction if status changed
    if (transaction.status === 'pending' && status !== 'pending') {
      await Transaction.update(transaction.id, {
        status,
        mpesa_result_code: result.ResultCode,
        mpesa_result_desc: result.ResultDesc,
        payment_status_message: message,
        updated_at: new Date()
      });

      logger.info('Transaction status updated from query', {
        transaction_id: transaction.id,
        status
      });
    }

    res.json({
      success: true,
      data: {
        transaction_id: transaction.id,
        status,
        message,
        ResultCode: result.ResultCode,
        ResultDesc: result.ResultDesc
      }
    });
  } catch (error) {
    logger.error('Status query failed', {
      error: error.message,
      stack: error.stack,
      checkoutRequestId: req.params.checkoutRequestId
    });

    res.status(500).json({
      success: false,
      message: 'Failed to query transaction status'
    });
  }
};

/**
 * Get transaction payment status
 * GET /api/mpesa/transaction/:transactionId/status
 */
exports.getTransactionStatus = async (req, res) => {
  try {
    const { transactionId } = req.params;
    const countyId = req.user.county_id;

    // Find transaction
    const transaction = await Transaction.findById(transactionId);

    if (!transaction) {
      return res.status(404).json({
        success: false,
        message: 'Transaction not found'
      });
    }

    // County isolation check
    if (transaction.county_id !== countyId) {
      return res.status(403).json({
        success: false,
        message: 'Access denied'
      });
    }

    res.json({
      success: true,
      data: {
        transaction_id: transaction.id,
        status: transaction.status,
        payment_method: transaction.payment_method,
        mpesa_receipt_number: transaction.mpesa_receipt_number,
        payment_status_message: transaction.payment_status_message,
        amount: transaction.amount,
        created_at: transaction.created_at,
        completed_at: transaction.completed_at
      }
    });
  } catch (error) {
    logger.error('Get transaction status failed', {
      error: error.message,
      transactionId: req.params.transactionId
    });

    res.status(500).json({
      success: false,
      message: 'Failed to get transaction status'
    });
  }
};

/**
 * Retry failed payment
 * POST /api/mpesa/retry/:transactionId
 */
exports.retryPayment = async (req, res) => {
  try {
    const { transactionId } = req.params;
    const { phone_number } = req.body;
    const countyId = req.user.county_id;

    if (!phone_number) {
      return res.status(400).json({
        success: false,
        message: 'Phone number is required'
      });
    }

    // Find transaction
    const transaction = await Transaction.findById(transactionId);

    if (!transaction) {
      return res.status(404).json({
        success: false,
        message: 'Transaction not found'
      });
    }

    // County isolation check
    if (transaction.county_id !== countyId) {
      return res.status(403).json({
        success: false,
        message: 'Access denied'
      });
    }

    // Check if transaction can be retried
    if (transaction.status === 'completed') {
      return res.status(400).json({
        success: false,
        message: 'Transaction is already completed'
      });
    }

    // Reset transaction status
    await Transaction.update(transactionId, {
      status: 'pending',
      mpesa_checkout_request_id: null,
      mpesa_merchant_request_id: null,
      mpesa_result_code: null,
      mpesa_result_desc: null,
      payment_status_message: 'Retrying payment',
      updated_at: new Date()
    });

    logger.info('Retrying payment', {
      transaction_id: transactionId,
      phone_number
    });

    // Initiate new STK push
    const result = await mpesaService.initiateSTKPush({
      phone_number,
      amount: transaction.amount,
      account_reference: transaction.transaction_ref,
      transaction_desc: `Retry: Payment for ${transaction.service_name}`
    });

    // Update transaction
    await Transaction.update(transactionId, {
      mpesa_checkout_request_id: result.CheckoutRequestID,
      mpesa_merchant_request_id: result.MerchantRequestID,
      payment_phone: phone_number,
      updated_at: new Date()
    });

    res.json({
      success: true,
      message: 'Payment retry initiated. Please check your phone.',
      data: {
        transaction_id: transactionId,
        CheckoutRequestID: result.CheckoutRequestID
      }
    });
  } catch (error) {
    logger.error('Payment retry failed', {
      error: error.message,
      transactionId: req.params.transactionId
    });

    res.status(500).json({
      success: false,
      message: 'Failed to retry payment'
    });
  }
};

// Made with Bob
