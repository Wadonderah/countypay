/**
 * County Revenue Collection System - Express Application Configuration
 * 
 * This file configures the Express application with middleware, routes,
 * and error handling for the multi-tenant revenue collection system.
 */

const express = require('express');
const { randomUUID } = require('node:crypto');
const helmet = require('helmet');
const compression = require('compression');
const morgan = require('morgan');
const corsConfig = require('./config/cors');
const logger = require('./config/logger');
const errorModule = require('./middleware/errorHandler');
const errorHandler = errorModule;
const { notFoundHandler } = errorModule;
const { parseTrustProxy } = require('./config/environment');

// Import routes
const authRoutes = require('./routes/auth');
const transactionRoutes = require('./routes/transactions');
const dashboardRoutes = require('./routes/dashboard');
const syncRoutes = require('./routes/sync');
const serviceRoutes = require('./routes/services');
const wardRoutes = require('./routes/wards');
const userRoutes = require('./routes/users');
const mpesaRoutes = require('./routes/mpesa');

// Create Express app
const app = express();

// Only trust proxy headers when the deployment explicitly configures the hop
// count or address ranges. This also protects IP-based throttling.
app.set('trust proxy', parseTrustProxy(process.env.TRUST_PROXY));

app.use((req, res, next) => {
  const suppliedId = req.get('X-Request-Id');
  req.id = suppliedId && /^[A-Za-z0-9._-]{1,128}$/.test(suppliedId)
    ? suppliedId
    : randomUUID();
  res.setHeader('X-Request-Id', req.id);
  next();
});

// This API serves JSON and has no inline browser UI.
app.use(helmet({ crossOriginEmbedderPolicy: false }));

// CORS configuration
app.use(corsConfig);

// Compression middleware
app.use(compression());

// Body parsing middleware
app.use(express.json({ limit: '1mb' }));
app.use(express.urlencoded({ extended: true, limit: '1mb', parameterLimit: 100 }));

// Log request metadata only; URLs, query strings, remote IPs, and user agents
// can contain personal data or credentials and are deliberately omitted.
app.use(morgan((tokens, req, res) => JSON.stringify({
  requestId: req.id,
  method: tokens.method(req, res),
  status: Number(tokens.status(req, res)),
  durationMs: Number(tokens['response-time'](req, res)),
}), { stream: logger.stream }));

// Health check endpoint
app.get('/health', (req, res) => {
  res.status(200).json({
    status: 'healthy',
    timestamp: new Date().toISOString(),
    uptime: process.uptime(),
    environment: process.env.NODE_ENV || 'development',
  });
});

// API version info
app.get('/api', (req, res) => {
  res.json({
    name: 'County Revenue Collection System API',
    version: '1.0.0',
    description: 'Multi-tenant revenue collection system for Kenya counties',
    endpoints: {
      auth: '/api/auth',
      transactions: '/api/transactions',
      dashboard: '/api/dashboard',
      sync: '/api/sync',
      services: '/api/services',
      wards: '/api/wards',
      users: '/api/users',
      mpesa: '/api/mpesa/status',
    },
  });
});

// Mount API routes
app.use('/api/auth', authRoutes);
app.use('/api/transactions', transactionRoutes);
app.use('/api/dashboard', dashboardRoutes);
app.use('/api/sync', syncRoutes);
app.use('/api/services', serviceRoutes);
app.use('/api/wards', wardRoutes);
app.use('/api/users', userRoutes);
app.use('/api/mpesa', mpesaRoutes);

// 404 handler for undefined routes
app.use(notFoundHandler);

// Global error handler (must be last)
app.use(errorHandler);

module.exports = app;

// Made with Bob
