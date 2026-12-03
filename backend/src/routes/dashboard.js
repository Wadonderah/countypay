/**
 * Dashboard Routes
 * 
 * Handles dashboard analytics and reporting endpoints
 */

const express = require('express');
const router = express.Router();
const dashboardController = require('../controllers/dashboardController');
const { authenticate } = require('../middleware/auth');
const { enforceCountyIsolation } = require('../middleware/countyIsolation');
const { requireAnyRole } = require('../middleware/roleGuard');

// Apply authentication and county isolation to all routes
router.use(authenticate);
router.use(enforceCountyIsolation);
router.use(requireAnyRole);

/**
 * @route   GET /api/dashboard/summary
 * @desc    Get a role-scoped dashboard summary
 * @access  Private (All roles)
 */
router.get(
  '/summary',
  dashboardController.getDashboardSummary
);

module.exports = router;

// Made with Bob
