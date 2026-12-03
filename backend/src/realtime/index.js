const jwt = require('jsonwebtoken');
const logger = require('../config/logger');
const jwtConfig = require('../config/jwt');
const countyRooms = require('./county_rooms');

/**
 * Socket.io Real-time Connection Handler
 * Manages WebSocket connections with county-based room isolation
 */

/**
 * Initialize Socket.io with authentication and county isolation
 * @param {Object} io - Socket.io server instance
 */
function initializeSocketIO(io) {
  // Middleware for authentication
  io.use(async (socket, next) => {
    try {
      const token = socket.handshake.auth.token || socket.handshake.headers.authorization?.replace('Bearer ', '');

      if (!token) {
        logger.warn('Socket connection without token', {
          socket_id: socket.id,
          ip: socket.handshake.address
        });
        return next(new Error('Authentication token required'));
      }

      // Verify JWT token
      const decoded = jwt.verify(token, jwtConfig.secret);

      if (!decoded.county_id) {
        logger.warn('Token missing county_id', {
          socket_id: socket.id,
          user_id: decoded.id
        });
        return next(new Error('Invalid token: missing county_id'));
      }

      // Attach user data to socket
      socket.user = {
        id: decoded.id,
        email: decoded.email,
        role: decoded.role,
        county_id: decoded.county_id,
        ward_id: decoded.ward_id
      };

      logger.info('Socket authenticated', {
        socket_id: socket.id,
        user_id: decoded.id,
        county_id: decoded.county_id,
        role: decoded.role
      });

      next();
    } catch (error) {
      logger.error('Socket authentication failed', {
        error: error.message,
        socket_id: socket.id
      });

      if (error.name === 'TokenExpiredError') {
        return next(new Error('Token expired'));
      } else if (error.name === 'JsonWebTokenError') {
        return next(new Error('Invalid token'));
      }

      return next(new Error('Authentication failed'));
    }
  });

  // Connection handler
  io.on('connection', async (socket) => {
    const { id: userId, county_id: countyId, role } = socket.user;

    logger.info('Client connected', {
      socket_id: socket.id,
      user_id: userId,
      county_id: countyId,
      role
    });

    // Automatically join county room
    try {
      await countyRooms.joinRoom(socket, countyId, userId);

      // Send connection success event
      socket.emit('connected', {
        success: true,
        county_id: countyId,
        user_id: userId,
        room: `county_${countyId}`,
        timestamp: new Date()
      });

      // Notify other users in the county (optional)
      socket.to(`county_${countyId}`).emit('user_activity', {
        user_id: userId,
        activity: 'connected',
        role,
        timestamp: new Date()
      });
    } catch (error) {
      logger.error('Failed to join county room', {
        error: error.message,
        socket_id: socket.id,
        user_id: userId,
        county_id: countyId
      });

      socket.emit('error', {
        message: 'Failed to join county room',
        code: 'ROOM_JOIN_FAILED'
      });
    }

    // Handle explicit room join (if needed)
    socket.on('join_county_room', async (data) => {
      try {
        const requestedCountyId = data.county_id;

        // Verify user can only join their own county room
        if (requestedCountyId !== countyId) {
          logger.warn('County isolation violation attempt', {
            user_id: userId,
            user_county: countyId,
            requested_county: requestedCountyId
          });

          socket.emit('error', {
            message: 'Access denied: Cannot join other county rooms',
            code: 'COUNTY_ISOLATION_VIOLATION'
          });
          return;
        }

        await countyRooms.joinRoom(socket, requestedCountyId, userId);

        socket.emit('room_joined', {
          success: true,
          county_id: requestedCountyId,
          room: `county_${requestedCountyId}`
        });
      } catch (error) {
        logger.error('Room join failed', {
          error: error.message,
          socket_id: socket.id,
          user_id: userId
        });

        socket.emit('error', {
          message: 'Failed to join room',
          code: 'ROOM_JOIN_ERROR'
        });
      }
    });

    // Handle room leave
    socket.on('leave_county_room', async (data) => {
      try {
        const requestedCountyId = data.county_id;

        await countyRooms.leaveRoom(socket, requestedCountyId, userId);

        socket.emit('room_left', {
          success: true,
          county_id: requestedCountyId
        });
      } catch (error) {
        logger.error('Room leave failed', {
          error: error.message,
          socket_id: socket.id,
          user_id: userId
        });
      }
    });

    // Handle ping/pong for connection health check
    socket.on('ping', () => {
      socket.emit('pong', {
        timestamp: new Date()
      });
    });

    // Handle custom events (if needed)
    socket.on('request_dashboard_update', async () => {
      try {
        // Import here to avoid circular dependency
        const dashboardController = require('../controllers/dashboardController');
        
        // Get dashboard data for user's county
        const dashboardData = await dashboardController.getDashboardDataForSocket(countyId);
        
        socket.emit('dashboard_update', dashboardData);
      } catch (error) {
        logger.error('Dashboard update request failed', {
          error: error.message,
          socket_id: socket.id,
          user_id: userId
        });

        socket.emit('error', {
          message: 'Failed to fetch dashboard data',
          code: 'DASHBOARD_ERROR'
        });
      }
    });

    // Handle disconnection
    socket.on('disconnect', async (reason) => {
      logger.info('Client disconnected', {
        socket_id: socket.id,
        user_id: userId,
        county_id: countyId,
        reason
      });

      try {
        // Leave county room
        await countyRooms.leaveRoom(socket, countyId, userId);

        // Notify other users (optional)
        io.to(`county_${countyId}`).emit('user_activity', {
          user_id: userId,
          activity: 'disconnected',
          role,
          timestamp: new Date()
        });
      } catch (error) {
        logger.error('Disconnect cleanup failed', {
          error: error.message,
          socket_id: socket.id,
          user_id: userId
        });
      }
    });

    // Handle errors
    socket.on('error', (error) => {
      logger.error('Socket error', {
        error: error.message,
        socket_id: socket.id,
        user_id: userId
      });
    });

    // Handle connection errors
    socket.on('connect_error', (error) => {
      logger.error('Socket connection error', {
        error: error.message,
        socket_id: socket.id,
        user_id: userId
      });
    });
  });

  // Periodic dashboard updates (every 30 seconds)
  setInterval(async () => {
    try {
      // Get all active county rooms
      const rooms = await countyRooms.getAllActiveRooms();

      for (const room of rooms) {
        const countyId = room.county_id;
        
        // Import here to avoid circular dependency
        const dashboardController = require('../controllers/dashboardController');
        
        // Get dashboard data
        const dashboardData = await dashboardController.getDashboardDataForSocket(countyId);
        
        // Emit to county room
        io.to(`county_${countyId}`).emit('dashboard_update', dashboardData);
      }
    } catch (error) {
      logger.error('Periodic dashboard update failed', {
        error: error.message
      });
    }
  }, 30000); // 30 seconds

  logger.info('Socket.io initialized successfully');
}

/**
 * Emit event to specific county room
 * @param {Object} io - Socket.io server instance
 * @param {number} countyId - County ID
 * @param {string} event - Event name
 * @param {Object} data - Event data
 */
function emitToCounty(io, countyId, event, data) {
  try {
    const room = `county_${countyId}`;
    io.to(room).emit(event, {
      ...data,
      timestamp: new Date()
    });

    logger.info('Event emitted to county', {
      event,
      county_id: countyId,
      room
    });
  } catch (error) {
    logger.error('Failed to emit event to county', {
      error: error.message,
      event,
      county_id: countyId
    });
  }
}

/**
 * Emit event to all connected clients
 * @param {Object} io - Socket.io server instance
 * @param {string} event - Event name
 * @param {Object} data - Event data
 */
function emitToAll(io, event, data) {
  try {
    io.emit(event, {
      ...data,
      timestamp: new Date()
    });

    logger.info('Event emitted to all clients', {
      event
    });
  } catch (error) {
    logger.error('Failed to emit event to all', {
      error: error.message,
      event
    });
  }
}

/**
 * Get connected clients count for a county
 * @param {Object} io - Socket.io server instance
 * @param {number} countyId - County ID
 * @returns {number} Number of connected clients
 */
async function getCountyClientsCount(io, countyId) {
  try {
    const room = `county_${countyId}`;
    const sockets = await io.in(room).fetchSockets();
    return sockets.length;
  } catch (error) {
    logger.error('Failed to get county clients count', {
      error: error.message,
      county_id: countyId
    });
    return 0;
  }
}

/**
 * Disconnect all clients in a county (admin function)
 * @param {Object} io - Socket.io server instance
 * @param {number} countyId - County ID
 * @param {string} reason - Disconnect reason
 */
async function disconnectCountyClients(io, countyId, reason = 'Admin action') {
  try {
    const room = `county_${countyId}`;
    const sockets = await io.in(room).fetchSockets();

    for (const socket of sockets) {
      socket.emit('force_disconnect', {
        reason,
        timestamp: new Date()
      });
      socket.disconnect(true);
    }

    logger.info('County clients disconnected', {
      county_id: countyId,
      count: sockets.length,
      reason
    });
  } catch (error) {
    logger.error('Failed to disconnect county clients', {
      error: error.message,
      county_id: countyId
    });
  }
}

module.exports = {
  initializeSocketIO,
  emitToCounty,
  emitToAll,
  getCountyClientsCount,
  disconnectCountyClients
};

// Made with Bob
