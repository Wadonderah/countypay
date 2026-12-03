/**
 * County Revenue Collection System - Backend Server Entry Point
 * 
 * This file initializes and starts the Express server with Socket.io support.
 * It handles graceful shutdown and error handling for the server process.
 */

require('dotenv').config();
const { validateRuntimeEnvironment } = require('./config/environment');
validateRuntimeEnvironment(process.env);

const app = require('./app');
const { createServer } = require('http');
const { initializeSocket } = require('./config/socket');
const logger = require('./config/logger');
const { pool } = require('./config/db');

const PORT = process.env.PORT || 3000;
const NODE_ENV = process.env.NODE_ENV || 'development';

// Create HTTP server
const httpServer = createServer(app);

// Initialize Socket.io
const io = initializeSocket(httpServer);

// Make io accessible to routes
app.set('io', io);

// Start server
httpServer.listen(PORT, () => {
  logger.info(`🚀 County Revenue Collection System Backend`);
  logger.info(`📡 Server running on port ${PORT}`);
  logger.info(`🌍 Environment: ${NODE_ENV}`);
  logger.info(`🔌 WebSocket server initialized`);
  logger.info(`⏰ Started at: ${new Date().toISOString()}`);
});

// Graceful shutdown handler
const gracefulShutdown = async (signal) => {
  logger.info(`\n${signal} received. Starting graceful shutdown...`);
  
  // Stop accepting new connections
  httpServer.close(async () => {
    logger.info('HTTP server closed');
    
    try {
      // Close database connections
      await pool.end();
      logger.info('Database connections closed');
      
      // Close Socket.io connections
      io.close(() => {
        logger.info('Socket.io connections closed');
        logger.info('Graceful shutdown completed');
        process.exit(0);
      });
    } catch (error) {
      logger.error('Graceful shutdown failed', { code: error.code });
      process.exit(1);
    }
  });
  
  // Force shutdown after 30 seconds
  setTimeout(() => {
    logger.error('Forced shutdown after timeout');
    process.exit(1);
  }, 30000);
};

// Handle shutdown signals
process.on('SIGTERM', () => gracefulShutdown('SIGTERM'));
process.on('SIGINT', () => gracefulShutdown('SIGINT'));

// Handle uncaught exceptions
process.on('uncaughtException', (error) => {
  logger.error('Uncaught exception', { errorName: error.name, code: error.code });
  gracefulShutdown('UNCAUGHT_EXCEPTION');
});

// Handle unhandled promise rejections
process.on('unhandledRejection', (reason) => {
  logger.error('Unhandled promise rejection', {
    errorName: reason instanceof Error ? reason.name : 'NonErrorRejection',
    code: reason instanceof Error ? reason.code : undefined,
  });
  gracefulShutdown('UNHANDLED_REJECTION');
});

module.exports = { httpServer, io };

// Made with Bob
