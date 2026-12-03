/**
 * Transaction Routes
 * 
 * Handles transaction-related endpoints with county isolation
 */

const express = require('express');
const router = express.Router();
const transactionController = require('../controllers/transactionController');
const { authenticate } = require('../middleware/auth');
const { enforceCountyIsolation } = require('../middleware/countyIsolation');
const { requireAnyRole } = require('../middleware/roleGuard');
const { validatePagination, sanitizeInput, validateRequiredFields } = require('../middleware/validation');

// Apply authentication and county isolation to all routes
router.use(authenticate);
router.use(enforceCountyIsolation);
router.use(requireAnyRole);

/**
 * @route   GET /api/transactions
 * @desc    Get all transactions with filters
 * @access  Private (All roles; result scope follows authorization matrix)
 */
router.get(
  '/',
  validatePagination,
  transactionController.getTransactions
);

/**
 * @route   GET /api/transactions/:id
 * @desc    Get transaction by ID
 * @access  Private (All roles; result scope follows authorization matrix)
 */
router.get(
  '/:id',
  transactionController.getTransactionById
);

/**
 * @route   POST /api/transactions
 * @desc    Create new transaction
 * @access  Private (Officer only)
 */
router.post(
  '/',
  sanitizeInput,
  validateRequiredFields(['clientTransactionId', 'serviceId', 'amountMinor', 'currency', 'paymentMethod']),
  transactionController.createTransaction
);

module.exports = router;

// Made with Bob
