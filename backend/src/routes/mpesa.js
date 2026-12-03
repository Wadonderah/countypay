const express = require('express');
const router = express.Router();
const mpesaController = require('../controllers/mpesaController');
const auth = require('../middleware/auth');
const countyIsolation = require('../middleware/countyIsolation');
const { body, param } = require('express-validator');
const { validate } = require('../middleware/validation');

/**
 * M-Pesa Payment Routes
 * All routes except callback require authentication and county isolation
 */

/**
 * @route   POST /api/mpesa/stk-push
 * @desc    Initiate STK Push payment
 * @access  Private (Officer, Supervisor, CFO)
 */
router.post(
  '/stk-push',
  auth,
  countyIsolation,
  [
    body('transaction_id')
      .notEmpty()
      .withMessage('Transaction ID is required')
      .isUUID()
      .withMessage('Invalid transaction ID format'),
    body('phone_number')
      .notEmpty()
      .withMessage('Phone number is required')
      .matches(/^(\+?254|0)?[17]\d{8}$/)
      .withMessage('Invalid Kenyan phone number format'),
    body('amount')
      .notEmpty()
      .withMessage('Amount is required')
      .isFloat({ min: 1 })
      .withMessage('Amount must be at least 1 KES'),
    body('account_reference')
      .optional()
      .isLength({ max: 12 })
      .withMessage('Account reference must not exceed 12 characters'),
    body('transaction_desc')
      .optional()
      .isLength({ max: 13 })
      .withMessage('Transaction description must not exceed 13 characters')
  ],
  validate,
  mpesaController.initiateSTKPush
);

/**
 * @route   POST /api/mpesa/callback
 * @desc    Handle M-Pesa payment callback
 * @access  Public (Called by M-Pesa)
 * @note    No authentication - validated by IP whitelist
 */
router.post('/callback', mpesaController.handleCallback);

/**
 * @route   GET /api/mpesa/query/:checkoutRequestId
 * @desc    Query transaction status from M-Pesa
 * @access  Private (Officer, Supervisor, CFO)
 */
router.get(
  '/query/:checkoutRequestId',
  auth,
  countyIsolation,
  [
    param('checkoutRequestId')
      .notEmpty()
      .withMessage('CheckoutRequestID is required')
      .isString()
      .withMessage('Invalid CheckoutRequestID format')
  ],
  validate,
  mpesaController.queryTransactionStatus
);

/**
 * @route   GET /api/mpesa/transaction/:transactionId/status
 * @desc    Get transaction payment status
 * @access  Private (Officer, Supervisor, CFO)
 */
router.get(
  '/transaction/:transactionId/status',
  auth,
  countyIsolation,
  [
    param('transactionId')
      .notEmpty()
      .withMessage('Transaction ID is required')
      .isUUID()
      .withMessage('Invalid transaction ID format')
  ],
  validate,
  mpesaController.getTransactionStatus
);

/**
 * @route   POST /api/mpesa/retry/:transactionId
 * @desc    Retry failed payment
 * @access  Private (Officer, Supervisor, CFO)
 */
router.post(
  '/retry/:transactionId',
  auth,
  countyIsolation,
  [
    param('transactionId')
      .notEmpty()
      .withMessage('Transaction ID is required')
      .isUUID()
      .withMessage('Invalid transaction ID format'),
    body('phone_number')
      .notEmpty()
      .withMessage('Phone number is required')
      .matches(/^(\+?254|0)?[17]\d{8}$/)
      .withMessage('Invalid Kenyan phone number format')
  ],
  validate,
  mpesaController.retryPayment
);

module.exports = router;

// Made with Bob
