/**
 * Revenue Service Controller
 * 
 * Handles revenue service CRUD operations with county isolation
 */

const RevenueServiceModel = require('../models/RevenueService');
const { ApiError, asyncHandler } = require('../middleware/errorHandler');
const logger = require('../config/logger');
const { toApiRevenueService } = require('../utils/apiSerializers');

const parseServiceId = (value) => {
  if (!/^[1-9][0-9]*$/.test(String(value || '')) || !Number.isSafeInteger(Number(value))) {
    throw new ApiError(400, 'serviceId must be a positive server ID');
  }
  return Number(value);
};

/**
 * Get all services for county
 * GET /api/services
 */
const getServices = asyncHandler(async (req, res) => {
  const countyId = req.countyId;
  const page = Number(req.query.page || '1');
  const limit = Number(req.query.limit || '20');
  if (!Number.isInteger(page) || page < 1) {
    throw new ApiError(400, 'page must be a positive integer');
  }
  if (!Number.isInteger(limit) || limit < 1 || limit > 100) {
    throw new ApiError(400, 'limit must be between 1 and 100');
  }

  const filters = {
    is_active: true,
    limit,
    offset: (page - 1) * limit,
  };

  const [services, total] = await Promise.all([
    RevenueServiceModel.getServicesByCounty(countyId, filters),
    RevenueServiceModel.getServiceCountByCounty(countyId, filters),
  ]);

  res.json({
    success: true,
    data: {
      services: services.map(toApiRevenueService),
    },
    meta: {
      page,
      limit,
      total,
      pages: Math.ceil(total / limit),
    },
  });
});

/**
 * Get service by ID
 * GET /api/services/:id
 */
const getServiceById = asyncHandler(async (req, res) => {
  const id = parseServiceId(req.params.id);
  const countyId = req.countyId;

  const service = await RevenueServiceModel.getServiceById(id, countyId);

  if (!service) {
    throw new ApiError(404, 'Service not found');
  }

  res.json({
    success: true,
    data: {
      service: toApiRevenueService(service),
    },
  });
});

/**
 * Get service statistics
 * GET /api/services/:id/stats
 */
const getServiceStats = asyncHandler(async (req, res) => {
  const { id } = req.params;
  const countyId = req.countyId;

  const stats = await RevenueServiceModel.getServiceStats(id, countyId);

  if (!stats) {
    throw new ApiError(404, 'Service not found');
  }

  res.json({
    success: true,
    data: {
      stats: {
        id: stats.id,
        name: stats.name,
        amount: parseFloat(stats.amount),
        serviceType: stats.service_type,
        totalTransactions: parseInt(stats.total_transactions),
        totalRevenue: parseFloat(stats.total_revenue),
        todayRevenue: parseFloat(stats.today_revenue),
        monthRevenue: parseFloat(stats.month_revenue),
      },
    },
  });
});

/**
 * Get popular services
 * GET /api/services/popular
 */
const getPopularServices = asyncHandler(async (req, res) => {
  const countyId = req.countyId;
  const { limit = 10 } = req.query;

  const services = await RevenueServiceModel.getPopularServices(countyId, parseInt(limit));

  res.json({
    success: true,
    data: {
      services: services.map(service => ({
        id: service.id,
        name: service.name,
        amount: parseFloat(service.amount),
        serviceType: service.service_type,
        transactionCount: parseInt(service.transaction_count),
        totalRevenue: parseFloat(service.total_revenue),
      })),
    },
  });
});

/**
 * Get service types
 * GET /api/services/types
 */
const getServiceTypes = asyncHandler(async (req, res) => {
  const countyId = req.countyId;

  const types = await RevenueServiceModel.getServiceTypes(countyId);

  res.json({
    success: true,
    data: {
      types: types.map(type => ({
        serviceType: type.service_type,
        count: parseInt(type.count),
      })),
    },
  });
});

/**
 * Create new service
 * POST /api/services
 */
const createService = asyncHandler(async (req, res) => {
  const { name, description, amount, serviceType } = req.body;
  const countyId = req.countyId;

  // Only CFOs can create services
  if (req.user.role !== 'cfo') {
    throw new ApiError(403, 'Only CFOs can create services');
  }

  // Validate amount
  if (!amount || amount <= 0) {
    throw new ApiError(400, 'Amount must be greater than 0');
  }

  const service = await RevenueServiceModel.createService({
    countyId,
    name,
    description,
    amount,
    serviceType,
  });

  logger.info('Service created', { serviceId: service.id, userId: req.user.userId });

  res.status(201).json({
    success: true,
    message: 'Service created successfully',
    data: {
      service: {
        id: service.id,
        name: service.name,
        description: service.description,
        amount: parseFloat(service.amount),
        serviceType: service.service_type,
        isActive: service.is_active,
      },
    },
  });
});

/**
 * Update service
 * PUT /api/services/:id
 */
const updateService = asyncHandler(async (req, res) => {
  const { id } = req.params;
  const { name, description, amount, serviceType, isActive } = req.body;
  const countyId = req.countyId;

  // Only CFOs can update services
  if (req.user.role !== 'cfo') {
    throw new ApiError(403, 'Only CFOs can update services');
  }

  // Validate amount if provided
  if (amount !== undefined && amount <= 0) {
    throw new ApiError(400, 'Amount must be greater than 0');
  }

  const service = await RevenueServiceModel.updateService(id, countyId, {
    name,
    description,
    amount,
    serviceType,
    isActive,
  });

  if (!service) {
    throw new ApiError(404, 'Service not found');
  }

  logger.info('Service updated', { serviceId: id, userId: req.user.userId });

  res.json({
    success: true,
    message: 'Service updated successfully',
    data: {
      service: {
        id: service.id,
        name: service.name,
        description: service.description,
        amount: parseFloat(service.amount),
        serviceType: service.service_type,
        isActive: service.is_active,
      },
    },
  });
});

/**
 * Deactivate service
 * PATCH /api/services/:id/deactivate
 */
const deactivateService = asyncHandler(async (req, res) => {
  const { id } = req.params;
  const countyId = req.countyId;

  // Only CFOs can deactivate services
  if (req.user.role !== 'cfo') {
    throw new ApiError(403, 'Only CFOs can deactivate services');
  }

  const success = await RevenueServiceModel.deactivateService(id, countyId);

  if (!success) {
    throw new ApiError(404, 'Service not found');
  }

  logger.info('Service deactivated', { serviceId: id, userId: req.user.userId });

  res.json({
    success: true,
    message: 'Service deactivated successfully',
  });
});

/**
 * Delete service
 * DELETE /api/services/:id
 */
const deleteService = asyncHandler(async (req, res) => {
  const { id } = req.params;
  const countyId = req.countyId;

  // Only CFOs can delete services
  if (req.user.role !== 'cfo') {
    throw new ApiError(403, 'Only CFOs can delete services');
  }

  try {
    const success = await RevenueServiceModel.deleteService(id, countyId);

    if (!success) {
      throw new ApiError(404, 'Service not found');
    }

    logger.warn('Service deleted', { serviceId: id, userId: req.user.userId });

    res.json({
      success: true,
      message: 'Service deleted successfully',
    });
  } catch (error) {
    if (error.message.includes('existing transactions')) {
      throw new ApiError(400, 'Cannot delete service with existing transactions. Consider deactivating instead.');
    }
    throw error;
  }
});

module.exports = {
  getServices,
  getServiceById,
  getServiceStats,
  getPopularServices,
  getServiceTypes,
  createService,
  updateService,
  deactivateService,
  deleteService,
};

// Made with Bob
