/**
 * Sync Routes
 * 
 * Handles offline sync operations
 */

const express = require('express');
const router = express.Router();
const syncController = require('../controllers/syncController');
const { authenticate } = require('../middleware/auth');
const { enforceCountyIsolation } = require('../middleware/countyIsolation');
const { requireOfficer } = require('../middleware/roleGuard');
const { validateRequiredFields, sanitizeInput } = require('../middleware/validation');

// Apply authentication and county isolation to all routes
router.use(authenticate);
router.use(enforceCountyIsolation);

/**
 * @route   POST /api/sync/batch
 * @desc    Batch upload offline transactions
 * @access  Private (Officer)
 */
router.post(
  '/batch',
  requireOfficer,
  sanitizeInput,
  validateRequiredFields(['transactions']),
  syncController.batchUpload
);

module.exports = router;

// Made with Bob
