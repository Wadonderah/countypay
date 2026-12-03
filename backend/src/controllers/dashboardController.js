const TransactionModel = require('../models/Transaction');
const { ApiError, asyncHandler } = require('../middleware/errorHandler');

const getDashboardSummary = asyncHandler(async (req, res) => {
  const period = req.query.period || 'today';
  if (!['today', 'week', 'month'].includes(period)) {
    throw new ApiError(400, 'period must be today, week, or month');
  }

  let dateFrom;
  const dateTo = new Date().toISOString();
  switch (period) {
    case 'today':
      dateFrom = new Date().toISOString().slice(0, 10);
      break;
    case 'week':
      dateFrom = new Date(Date.now() - 7 * 24 * 60 * 60 * 1000).toISOString();
      break;
    case 'month':
      dateFrom = new Date(Date.now() - 30 * 24 * 60 * 60 * 1000).toISOString();
      break;
  }

  const filters = { date_from: dateFrom, date_to: dateTo };
  if (req.user.role === 'officer') {
    filters.officer_id = req.user.userId;
  } else if (req.user.role === 'supervisor') {
    if (!req.user.wardId) throw new ApiError(403, 'Supervisor must be assigned to a ward');
    filters.ward_id = req.user.wardId;
  }

  const summary = await TransactionModel.getRevenueSummary(req.countyId, filters);
  const revenueMinor = Number(summary.revenue_minor);
  if (!Number.isSafeInteger(revenueMinor)) {
    throw new ApiError(500, 'Revenue total exceeds the supported integer range');
  }

  res.json({
    success: true,
    data: {
      period,
      revenueMinor,
      transactionCount: Number.parseInt(summary.total_transactions, 10),
      pendingCount: Number.parseInt(summary.pending_count, 10),
    },
  });
});

module.exports = { getDashboardSummary };
