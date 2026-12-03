/**
 * Revenue Service Routes
 * 
 * Handles revenue service CRUD endpoints
 */

const express = require('express');
const router = express.Router();
const serviceController = require('../controllers/serviceController');
const { authenticate } = require('../middleware/auth');
const { enforceCountyIsolation } = require('../middleware/countyIsolation');
const { requireAnyRole } = require('../middleware/roleGuard');

// Apply authentication and county isolation to all routes
router.use(authenticate);
router.use(enforceCountyIsolation);

/**
 * @route   GET /api/services/:id
 * @desc    Get service by ID
 * @access  Private (All roles)
 */
router.get(
  '/:id',
  requireAnyRole,
  serviceController.getServiceById
);

/**
 * @route   GET /api/services
 * @desc    Get all services
 * @access  Private (All roles)
 */
router.get(
  '/',
  requireAnyRole,
  serviceController.getServices
);

module.exports = router;

// Made with Bob
