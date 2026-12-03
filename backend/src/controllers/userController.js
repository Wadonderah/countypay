const UserModel = require('../models/User');
const { ApiError, asyncHandler } = require('../middleware/errorHandler');
const { toApiUser } = require('../utils/apiSerializers');

const USER_ROLES = ['officer', 'supervisor', 'cfo', 'admin'];

const parseServerId = (value, field) => {
  if (!/^[1-9][0-9]*$/.test(String(value || ''))) {
    throw new ApiError(400, `${field} must be a positive server ID`);
  }
  const id = Number(value);
  if (!Number.isSafeInteger(id)) throw new ApiError(400, `${field} is outside the supported ID range`);
  return id;
};

const getUsers = asyncHandler(async (req, res) => {
  const { role, wardId, isActive } = req.query;
  const page = Number(req.query.page || '1');
  const limit = Number(req.query.limit || '20');
  if (!Number.isInteger(page) || page < 1) throw new ApiError(400, 'page must be a positive integer');
  if (!Number.isInteger(limit) || limit < 1 || limit > 100) {
    throw new ApiError(400, 'limit must be between 1 and 100');
  }
  if (req.user.role === 'supervisor') {
    if (!req.user.wardId) throw new ApiError(403, 'Supervisor must be assigned to a ward');
    if (wardId && String(parseServerId(wardId, 'wardId')) !== String(req.user.wardId)) {
      throw new ApiError(403, 'Access denied');
    }
  }
  if (role && !USER_ROLES.includes(role)) throw new ApiError(400, 'role is invalid');
  if (isActive !== undefined && !['true', 'false'].includes(isActive)) {
    throw new ApiError(400, 'isActive must be true or false');
  }

  const filters = {
    role,
    ward_id: req.user.role === 'supervisor'
      ? req.user.wardId
      : (wardId ? parseServerId(wardId, 'wardId') : undefined),
    is_active: isActive === undefined ? undefined : isActive === 'true',
    limit,
    offset: (page - 1) * limit,
  };
  const [users, total] = await Promise.all([
    UserModel.getUsersByCounty(req.countyId, filters),
    UserModel.getUserCountByCounty(req.countyId, filters),
  ]);

  res.json({
    success: true,
    data: { users: users.map(toApiUser) },
    meta: { page, limit, total, pages: Math.ceil(total / limit) },
  });
});

const getUserById = asyncHandler(async (req, res) => {
  const userId = parseServerId(req.params.userId, 'userId');
  if (req.user.role === 'officer' && String(userId) !== String(req.user.userId)) {
    throw new ApiError(403, 'Access denied');
  }

  const user = await UserModel.getUserById(userId, req.countyId);
  if (!user) throw new ApiError(404, 'User not found');
  if (req.user.role === 'supervisor'
      && (!req.user.wardId || String(user.ward_id) !== String(req.user.wardId))) {
    throw new ApiError(404, 'User not found');
  }
  res.json({ success: true, data: { user: toApiUser(user) } });
});

module.exports = { getUsers, getUserById };
