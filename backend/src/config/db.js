/**
 * PostgreSQL Database Configuration
 * 
 * Configures connection pool for PostgreSQL database with
 * multi-tenant county isolation support.
 */

const { Pool } = require('pg');
const logger = require('./logger');

// Database configuration
const config = {
  host: process.env.DB_HOST,
  port: Number.parseInt(process.env.DB_PORT, 10),
  database: process.env.DB_NAME,
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  max: parseInt(process.env.DB_POOL_MAX || '20', 10), // Maximum pool size
  min: parseInt(process.env.DB_POOL_MIN || '5', 10), // Minimum pool size
  idleTimeoutMillis: parseInt(process.env.DB_IDLE_TIMEOUT || '30000', 10),
  connectionTimeoutMillis: parseInt(process.env.DB_CONNECTION_TIMEOUT || '10000', 10),
  ssl: process.env.DB_SSL === 'true'
    ? { rejectUnauthorized: true, ca: process.env.DB_SSL_CA || undefined }
    : false,
};

// Create connection pool
const pool = new Pool(config);

// Pool error handler
pool.on('error', (err, client) => {
  logger.error('Unexpected error on an idle database connection', {
    code: err.code,
  });
});

// Pool connect event
pool.on('connect', (client) => {
  logger.debug('New client connected to database');
});

// Pool remove event
pool.on('remove', (client) => {
  logger.debug('Client removed from pool');
});

// Test database connection
const testConnection = async () => {
  let client;
  try {
    client = await pool.connect();
    const result = await client.query('SELECT NOW() as now, current_database() as database');
    
    logger.info('✅ Database connection successful');
    logger.info(`📊 Connected to database: ${result.rows[0].database}`);
    logger.info(`⏰ Database time: ${result.rows[0].now}`);
    
    return true;
  } catch (error) {
    logger.error('Database connection failed', { code: error.code });
    throw error;
  } finally {
    client?.release();
  }
};

// Query helper with logging
const query = async (text, params) => {
  const start = Date.now();
  try {
    const result = await pool.query(text, params);
    const duration = Date.now() - start;
    
    logger.debug('Database query completed', {
      durationMs: duration,
      rows: result.rowCount,
    });
    
    return result;
  } catch (error) {
    logger.error('Database query failed', { code: error.code });
    throw error;
  }
};

// Transaction helper
const transaction = async (callback) => {
  const client = await pool.connect();
  
  try {
    await client.query('BEGIN');
    const result = await callback(client);
    await client.query('COMMIT');
    return result;
  } catch (error) {
    try {
      await client.query('ROLLBACK');
    } catch (rollbackError) {
      logger.error('Database rollback failed', { code: rollbackError.code });
    }
    logger.error('Database transaction failed', { code: error.code });
    throw error;
  } finally {
    client.release();
  }
};

// Get pool statistics
const getPoolStats = () => {
  return {
    total: pool.totalCount,
    idle: pool.idleCount,
    waiting: pool.waitingCount,
  };
};

module.exports = {
  pool,
  query,
  transaction,
  testConnection,
  getPoolStats,
};

// Made with Bob
