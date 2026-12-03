/**
 * User Routes
 * 
 * Handles user management endpoints
 */

const express = require('express');
const router = express.Router();
const userController = require('../controllers/userController');
const { authenticate } = require('../middleware/auth');
const { enforceCountyIsolation } = require('../middleware/countyIsolation');
const { requireAnyRole, requireRole } = require('../middleware/roleGuard');

// Apply authentication and county isolation to all routes
router.use(authenticate);
router.use(enforceCountyIsolation);

/**
 * @route   GET /api/users/:userId
 * @desc    Get user by ID
 * @access  Private (All roles - own profile, Supervisor/CFO - all users)
 */
router.get(
  '/:userId',
  requireAnyRole,
  userController.getUserById
);

/**
 * @route   GET /api/users
 * @desc    Get all users
 * @access  Private (Supervisor, CFO)
 */
router.get(
  '/',
  requireRole(['supervisor', 'cfo', 'admin']),
  userController.getUsers
);

module.exports = router;

// Made with Bob
