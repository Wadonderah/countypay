const logger = require('../config/logger');

/**
 * County Rooms Management
 * Utilities for managing Socket.io rooms with county isolation
 */

// In-memory store for room members (use Redis in production)
const roomMembers = new Map();

/**
 * Join a county room
 * @param {Object} socket - Socket.io socket instance
 * @param {number} countyId - County ID
 * @param {string} userId - User ID
 */
async function joinRoom(socket, countyId, userId) {
  try {
    const roomName = `county_${countyId}`;

    // Join the room
    await socket.join(roomName);

    // Track room membership
    if (!roomMembers.has(roomName)) {
      roomMembers.set(roomName, new Set());
    }
    roomMembers.get(roomName).add(userId);

    logger.info('User joined county room', {
      socket_id: socket.id,
      user_id: userId,
      county_id: countyId,
      room: roomName,
      members_count: roomMembers.get(roomName).size
    });

    return {
      success: true,
      room: roomName,
      members_count: roomMembers.get(roomName).size
    };
  } catch (error) {
    logger.error('Failed to join room', {
      error: error.message,
      socket_id: socket.id,
      user_id: userId,
      county_id: countyId
    });
    throw error;
  }
}

/**
 * Leave a county room
 * @param {Object} socket - Socket.io socket instance
 * @param {number} countyId - County ID
 * @param {string} userId - User ID
 */
async function leaveRoom(socket, countyId, userId) {
  try {
    const roomName = `county_${countyId}`;

    // Leave the room
    await socket.leave(roomName);

    // Update room membership
    if (roomMembers.has(roomName)) {
      roomMembers.get(roomName).delete(userId);
      
      // Clean up empty rooms
      if (roomMembers.get(roomName).size === 0) {
        roomMembers.delete(roomName);
      }
    }

    logger.info('User left county room', {
      socket_id: socket.id,
      user_id: userId,
      county_id: countyId,
      room: roomName
    });

    return {
      success: true,
      room: roomName
    };
  } catch (error) {
    logger.error('Failed to leave room', {
      error: error.message,
      socket_id: socket.id,
      user_id: userId,
      county_id: countyId
    });
    throw error;
  }
}

/**
 * Get members of a county room
 * @param {number} countyId - County ID
 * @returns {Array} Array of user IDs
 */
function getRoomMembers(countyId) {
  const roomName = `county_${countyId}`;
  
  if (!roomMembers.has(roomName)) {
    return [];
  }

  return Array.from(roomMembers.get(roomName));
}

/**
 * Get member count for a county room
 * @param {number} countyId - County ID
 * @returns {number} Number of members
 */
function getRoomMemberCount(countyId) {
  const roomName = `county_${countyId}`;
  
  if (!roomMembers.has(roomName)) {
    return 0;
  }

  return roomMembers.get(roomName).size;
}

/**
 * Check if user is in a county room
 * @param {number} countyId - County ID
 * @param {string} userId - User ID
 * @returns {boolean} True if user is in room
 */
function isUserInRoom(countyId, userId) {
  const roomName = `county_${countyId}`;
  
  if (!roomMembers.has(roomName)) {
    return false;
  }

  return roomMembers.get(roomName).has(userId);
}

/**
 * Get all active rooms
 * @returns {Array} Array of room objects
 */
function getAllActiveRooms() {
  const rooms = [];

  for (const [roomName, members] of roomMembers.entries()) {
    if (members.size > 0) {
      // Extract county_id from room name (county_1 -> 1)
      const countyId = parseInt(roomName.replace('county_', ''));
      
      rooms.push({
        room: roomName,
        county_id: countyId,
        members_count: members.size,
        members: Array.from(members)
      });
    }
  }

  return rooms;
}

/**
 * Broadcast event to a county room
 * @param {Object} io - Socket.io server instance
 * @param {number} countyId - County ID
 * @param {string} event - Event name
 * @param {Object} data - Event data
 */
function broadcastToRoom(io, countyId, event, data) {
  try {
    const roomName = `county_${countyId}`;
    
    io.to(roomName).emit(event, {
      ...data,
      timestamp: new Date()
    });

    logger.info('Event broadcast to room', {
      event,
      room: roomName,
      county_id: countyId
    });
  } catch (error) {
    logger.error('Failed to broadcast to room', {
      error: error.message,
      event,
      county_id: countyId
    });
  }
}

/**
 * Broadcast event to specific user in a county
 * @param {Object} io - Socket.io server instance
 * @param {number} countyId - County ID
 * @param {string} userId - User ID
 * @param {string} event - Event name
 * @param {Object} data - Event data
 */
async function broadcastToUser(io, countyId, userId, event, data) {
  try {
    const roomName = `county_${countyId}`;
    
    // Get all sockets in the room
    const sockets = await io.in(roomName).fetchSockets();
    
    // Find socket for specific user
    for (const socket of sockets) {
      if (socket.user && socket.user.id === userId) {
        socket.emit(event, {
          ...data,
          timestamp: new Date()
        });

        logger.info('Event sent to specific user', {
          event,
          user_id: userId,
          county_id: countyId
        });
        break;
      }
    }
  } catch (error) {
    logger.error('Failed to broadcast to user', {
      error: error.message,
      event,
      user_id: userId,
      county_id: countyId
    });
  }
}

/**
 * Get room statistics
 * @returns {Object} Room statistics
 */
function getRoomStatistics() {
  const stats = {
    total_rooms: roomMembers.size,
    total_members: 0,
    rooms: []
  };

  for (const [roomName, members] of roomMembers.entries()) {
    const countyId = parseInt(roomName.replace('county_', ''));
    
    stats.total_members += members.size;
    stats.rooms.push({
      room: roomName,
      county_id: countyId,
      members_count: members.size
    });
  }

  return stats;
}

/**
 * Clear all room data (for testing or maintenance)
 */
function clearAllRooms() {
  roomMembers.clear();
  logger.info('All room data cleared');
}

/**
 * Remove user from all rooms (cleanup on disconnect)
 * @param {string} userId - User ID
 */
function removeUserFromAllRooms(userId) {
  let removedCount = 0;

  for (const [roomName, members] of roomMembers.entries()) {
    if (members.has(userId)) {
      members.delete(userId);
      removedCount++;

      // Clean up empty rooms
      if (members.size === 0) {
        roomMembers.delete(roomName);
      }
    }
  }

  if (removedCount > 0) {
    logger.info('User removed from rooms', {
      user_id: userId,
      rooms_count: removedCount
    });
  }

  return removedCount;
}

/**
 * Validate county access for user
 * @param {number} userCountyId - User's county ID
 * @param {number} requestedCountyId - Requested county ID
 * @returns {boolean} True if access allowed
 */
function validateCountyAccess(userCountyId, requestedCountyId) {
  // Users can only access their own county
  return userCountyId === requestedCountyId;
}

module.exports = {
  joinRoom,
  leaveRoom,
  getRoomMembers,
  getRoomMemberCount,
  isUserInRoom,
  getAllActiveRooms,
  broadcastToRoom,
  broadcastToUser,
  getRoomStatistics,
  clearAllRooms,
  removeUserFromAllRooms,
  validateCountyAccess
};

// Made with Bob
