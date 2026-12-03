/**
 * Authentication Routes
 * 
 * Handles authentication endpoints
 */

const express = require('express');
const router = express.Router();
const authController = require('../controllers/authController');
const { authenticate } = require('../middleware/auth');
const { validateRequiredFields, validateEmailField, sanitizeInput } = require('../middleware/validation');
const { createRateLimiter } = require('../middleware/rateLimiter');

const loginRateLimit = createRateLimiter({ name: 'login', windowSeconds: 900, max: 10, ipMax: 60, includeIdentity: true });
const refreshRateLimit = createRateLimiter({ name: 'refresh', windowSeconds: 60, max: 30 });
const forgotPasswordRateLimit = createRateLimiter({ name: 'forgot-password', windowSeconds: 3600, max: 5, ipMax: 20, includeIdentity: true });
const resetPasswordRateLimit = createRateLimiter({ name: 'password-reset', windowSeconds: 3600, max: 10 });

/**
 * @route   POST /api/auth/login
 * @desc    Login user
 * @access  Public
 */
router.post(
  '/login',
  sanitizeInput,
  validateRequiredFields(['email', 'password']),
  validateEmailField('email'),
  loginRateLimit,
  authController.login
);

/**
 * @route   POST /api/auth/refresh
 * @desc    Refresh access token
 * @access  Public
 */
router.post(
  '/refresh',
  validateRequiredFields(['refreshToken']),
  refreshRateLimit,
  authController.refreshAccessToken
);

/**
 * @route   POST /api/auth/logout
 * @desc    Logout user
 * @access  Private
 */
router.post(
  '/logout',
  authenticate,
  validateRequiredFields(['refreshToken']),
  authController.logout
);

/**
 * @route   GET /api/auth/me
 * @desc    Get current user profile
 * @access  Private
 */
router.get(
  '/me',
  authenticate,
  authController.getCurrentUser
);

/**
 * @route   POST /api/auth/change-password
 * @desc    Change user password
 * @access  Private
 */
router.post(
  '/change-password',
  authenticate,
  sanitizeInput,
  validateRequiredFields(['currentPassword', 'newPassword']),
  authController.changePassword
);

/**
 * @route   POST /api/auth/forgot-password
 * @desc    Request password reset
 * @access  Public
 */
router.post(
  '/forgot-password',
  sanitizeInput,
  validateRequiredFields(['email']),
  validateEmailField('email'),
  forgotPasswordRateLimit,
  authController.forgotPassword
);

router.post(
  '/password-reset',
  sanitizeInput,
  validateRequiredFields(['token', 'newPassword']),
  resetPasswordRateLimit,
  authController.resetPassword
);

module.exports = router;

// Made with Bob
