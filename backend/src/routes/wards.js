/**
 * Ward Routes
 * 
 * Handles ward-related endpoints
 */

const express = require('express');
const router = express.Router();
const WardModel = require('../models/Ward');
const { authenticate } = require('../middleware/auth');
const { enforceCountyIsolation } = require('../middleware/countyIsolation');
const { requireAnyRole } = require('../middleware/roleGuard');
const { ApiError, asyncHandler } = require('../middleware/errorHandler');
const { toApiWard } = require('../utils/apiSerializers');

const parseWardId = (value) => {
  if (!/^[1-9][0-9]*$/.test(String(value || '')) || !Number.isSafeInteger(Number(value))) {
    throw new ApiError(400, 'wardId must be a positive server ID');
  }
  return Number(value);
};

// Apply authentication and county isolation to all routes
router.use(authenticate);
router.use(enforceCountyIsolation);
router.use(requireAnyRole);

/**
 * @route   GET /api/wards
 * @desc    Get all wards for county
 * @access  Private (All roles)
 */
router.get(
  '/',
  asyncHandler(async (req, res) => {
    const countyId = req.countyId;
    const page = Number(req.query.page || '1');
    const limit = Number(req.query.limit || '20');
    if (!Number.isInteger(page) || page < 1) {
      throw new ApiError(400, 'page must be a positive integer');
    }
    if (!Number.isInteger(limit) || limit < 1 || limit > 100) {
      throw new ApiError(400, 'limit must be between 1 and 100');
    }

    let wards;
    let total;
    if (['officer', 'supervisor'].includes(req.user.role)) {
      if (!req.user.wardId) throw new ApiError(403, 'User must be assigned to a ward');
      const assignedWard = await WardModel.getWardById(req.user.wardId, countyId);
      total = assignedWard ? 1 : 0;
      wards = page === 1 && assignedWard ? [assignedWard] : [];
    } else {
      const filters = { limit, offset: (page - 1) * limit };
      [wards, total] = await Promise.all([
        WardModel.getWardsByCounty(countyId, filters),
        WardModel.getWardCountByCounty(countyId),
      ]);
    }

    res.json({
      success: true,
      data: {
        wards: wards.map(toApiWard),
      },
      meta: { page, limit, total, pages: Math.ceil(total / limit) },
    });
  })
);

/**
 * @route   GET /api/wards/:id
 * @desc    Get ward by ID
 * @access  Private (All roles)
 */
router.get(
  '/:id',
  asyncHandler(async (req, res) => {
    const id = parseWardId(req.params.id);
    const countyId = req.countyId;

    const ward = await WardModel.getWardById(id, countyId);

    if (!ward) {
      throw new ApiError(404, 'Ward not found');
    }
    if (['officer', 'supervisor'].includes(req.user.role)
        && String(ward.id) !== String(req.user.wardId)) {
      throw new ApiError(404, 'Ward not found');
    }

    res.json({
      success: true,
      data: {
        ward: toApiWard(ward),
      },
    });
  })
);

module.exports = router;

// Made with Bob
