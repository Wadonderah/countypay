const cors = require('cors');
const logger = require('./logger');
const { ApiError } = require('../middleware/errorHandler');
const { parseOrigins } = require('./environment');

const allowedOrigins = parseOrigins(process.env);

module.exports = cors({
  origin: (origin, callback) => {
    // Native mobile clients and server-to-server callbacks do not send Origin.
    if (!origin) return callback(null, true);
    if (allowedOrigins.includes(origin)) return callback(null, true);

    logger.warn('CORS request rejected');
    return callback(new ApiError(403, 'Origin not allowed'));
  },
  credentials: false,
  methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
  allowedHeaders: ['Content-Type', 'Authorization', 'X-Requested-With', 'X-Request-Id'],
  exposedHeaders: ['X-Request-Id'],
  maxAge: 86400,
  optionsSuccessStatus: 204,
});
