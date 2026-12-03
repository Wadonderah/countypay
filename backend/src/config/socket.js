/**
 * Socket.IO configuration with database-backed authorization and county rooms.
 */

const { Server } = require('socket.io');
const { verifyAccessToken } = require('./jwt');
const { parseOrigins } = require('./environment');
const { query } = require('./db');
const logger = require('./logger');

const initializeSocket = (httpServer) => {
  const io = new Server(httpServer, {
    cors: {
      origin: parseOrigins(process.env),
      methods: ['GET', 'POST'],
      credentials: false,
    },
    pingTimeout: 60000,
    pingInterval: 25000,
  });

  io.use(async (socket, next) => {
    try {
      const authorization = socket.handshake.headers.authorization || '';
      const headerToken = /^Bearer ([^ ]+)$/.exec(authorization)?.[1];
      const token = socket.handshake.auth?.token || headerToken;
      if (!token) return next(new Error('Authentication token required'));

      const decoded = verifyAccessToken(token);
      const result = await query(
        `SELECT id, role, county_id, ward_id, is_active, auth_version
         FROM users WHERE id = $1`,
        [decoded.userId]
      );
      const user = result.rows[0];
      if (!user || !user.is_active
          || Number(decoded.authVersion) !== Number(user.auth_version)) {
        return next(new Error('Session is no longer valid'));
      }

      socket.userId = user.id;
      socket.countyId = user.county_id;
      socket.role = user.role;
      socket.wardId = user.ward_id;
      socket.authVersion = user.auth_version;
      return next();
    } catch (error) {
      logger.warn('Socket authentication failed', { code: error.code });
      return next(new Error('Invalid or expired token'));
    }
  });

  io.on('connection', (socket) => {
    logger.info('Socket client connected', { userId: socket.userId, countyId: socket.countyId });
    socket.join(`user_${socket.userId}`);
    socket.join(`county_${socket.countyId}_${socket.role}`);
    if (socket.role === 'supervisor' && socket.wardId) {
      socket.join(`ward_${socket.countyId}_${socket.wardId}`);
    }

    socket.emit('connected', {
      message: 'Connected to County Revenue System',
      countyId: socket.countyId,
      role: socket.role,
      timestamp: new Date().toISOString(),
    });
    socket.on('ping', () => socket.emit('pong', { timestamp: new Date().toISOString() }));
    socket.on('subscribe:dashboard', () => socket.emit('dashboard:subscribed', {
      message: 'Subscribed to dashboard updates', countyId: socket.countyId,
    }));
    socket.on('subscribe:transactions', () => socket.emit('transactions:subscribed', {
      message: 'Subscribed to transaction updates', countyId: socket.countyId,
    }));

    const principalCheck = setInterval(async () => {
      try {
        const result = await query(
          'SELECT role, county_id, ward_id, is_active, auth_version FROM users WHERE id = $1',
          [socket.userId]
        );
        const user = result.rows[0];
        if (!user || !user.is_active
            || String(user.county_id) !== String(socket.countyId)
            || user.role !== socket.role
            || Number(user.auth_version) !== Number(socket.authVersion)
            || String(user.ward_id || '') !== String(socket.wardId || '')) {
          socket.disconnect(true);
        }
      } catch (error) {
        logger.warn('Socket principal revalidation failed', { code: error.code });
        socket.disconnect(true);
      }
    }, 60_000);
    principalCheck.unref?.();

    socket.on('disconnect', (reason) => {
      clearInterval(principalCheck);
      logger.info('Socket client disconnected', { userId: socket.userId, reason });
    });
    socket.on('error', (error) => {
      logger.error('Socket error', { code: error.code, socketId: socket.id });
    });
  });

  io.emitToCounty = (countyId, event, data) => io.to(`county_${countyId}`).emit(event, data);
  io.emitToCountyRole = (countyId, role, event, data) => io.to(`county_${countyId}_${role}`).emit(event, data);
  io.getCountyClientsCount = async (countyId) => (await io.in(`county_${countyId}`).fetchSockets()).length;

  logger.info('Socket.IO server initialized');
  return io;
};

module.exports = { initializeSocket };
