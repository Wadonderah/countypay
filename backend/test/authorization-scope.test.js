const test = require('node:test');
const assert = require('node:assert/strict');
const Module = require('node:module');

const mockModule = (requestPath, exportsValue) => {
  const filename = require.resolve(requestPath);
  const mocked = new Module(filename);
  mocked.filename = filename;
  mocked.loaded = true;
  mocked.exports = exportsValue;
  require.cache[filename] = mocked;
};

const invoke = (handler, req) => new Promise((resolve, reject) => {
  const res = {
    statusCode: 200,
    status(code) { this.statusCode = code; return this; },
    json(body) { resolve({ status: this.statusCode, body }); },
  };
  handler(req, res, (error) => error ? reject(error) : undefined);
});

mockModule('../src/config/logger', {
  debug() {}, info() {}, warn() {}, error() {},
});

let userByIdArgs;
let userListArgs;
let userCountArgs;
const userModel = {
  getUserById: async (...args) => { userByIdArgs = args; return null; },
  getUsersByCounty: async (...args) => { userListArgs = args; return []; },
  getUserCountByCounty: async (...args) => { userCountArgs = args; return 0; },
};
mockModule('../src/models/User', userModel);
const userController = require('../src/controllers/userController');

let transactionListArgs;
let transactionByIdArgs;
let revenueSummaryArgs;
let createdTransactionData;
const transactionModel = {
  getTransactionsByCounty: async (...args) => { transactionListArgs = args; return []; },
  getTransactionCount: async () => 0,
  getTransactionById: async (...args) => { transactionByIdArgs = args; return null; },
  getTransactionByClientTransactionId: async () => null,
  matchesCreateRequest: () => true,
  generateTransactionRef: (countyId) => `CP-${countyId}-000001`,
  createTransaction: async (data) => {
    createdTransactionData = data;
    return {
      id: 43,
      client_transaction_id: data.clientTransactionId,
      transaction_ref: data.transactionRef,
      county_id: data.countyId,
      officer_id: data.officerId,
      ward_id: data.wardId,
      service_id: data.serviceId,
      service_name: 'Market Fee',
      amount_minor: data.amountMinor,
      currency: data.currency,
      payment_method: data.paymentMethod,
      payment_status: data.paymentStatus,
      sync_status: data.syncStatus,
      received_at: new Date('2026-10-28T09:00:00.000Z'),
      recorded_at: data.recordedAt,
    };
  },
  getRevenueSummary: async (...args) => {
    revenueSummaryArgs = args;
    return { revenue_minor: '100', total_transactions: '1', pending_count: '0' };
  },
};
mockModule('../src/models/Transaction', transactionModel);
let serviceListArgs;
let serviceByIdArgs;
let serviceToReturn = null;
const revenueServiceModel = {
  getServicesByCounty: async (...args) => { serviceListArgs = args; return []; },
  getServiceCountByCounty: async (...args) => { serviceListArgs.push(...args); return 0; },
  getServiceById: async (...args) => { serviceByIdArgs = args; return serviceToReturn; },
};
mockModule('../src/models/RevenueService', revenueServiceModel);
const transactionController = require('../src/controllers/transactionController');
const serviceController = require('../src/controllers/serviceController');
const wardQueries = [];
mockModule('../src/config/db', {
  query: async (sql, params) => {
    wardQueries.push({ sql, params });
    return { rows: /COUNT\(\*\)/i.test(sql) ? [{ count: '0' }] : [] };
  },
});
const wardModel = require('../src/models/Ward');
const dashboardController = require('../src/controllers/dashboardController');
let syncStatsArgs;
mockModule('../src/models/SyncQueue', {
  getSyncQueueStats: async (...args) => {
    syncStatsArgs = args;
    return { pending_count: '2', failed_count: '1' };
  },
});
const syncController = require('../src/controllers/syncController');
const ApiError = require('../src/middleware/errorHandler').ApiError;

test('user listing applies the supervisor ward from the active principal', async () => {
  const result = await invoke(userController.getUsers, {
    query: { page: '1', limit: '20' },
    user: { userId: 9, role: 'supervisor', wardId: 5 },
    countyId: 11,
  });

  assert.equal(result.status, 200);
  assert.equal(userListArgs[0], 11);
  assert.equal(userListArgs[1].ward_id, 5);
  assert.equal(userCountArgs[0], 11);
  assert.equal(userCountArgs[1].ward_id, 5);
});

test('supervisor cannot override their assigned ward in user listing', async () => {
  await assert.rejects(invoke(userController.getUsers, {
    query: { wardId: '6' },
    user: { userId: 9, role: 'supervisor', wardId: 5 },
    countyId: 11,
  }), (error) => error instanceof ApiError && error.statusCode === 403);
});

test('officer cannot read another user and user lookup is county-bound', async () => {
  await assert.rejects(invoke(userController.getUserById, {
    params: { userId: '10' },
    user: { userId: 9, role: 'officer' },
    countyId: 11,
  }), (error) => error instanceof ApiError && error.statusCode === 403);

  await assert.rejects(invoke(userController.getUserById, {
    params: { userId: '10' },
    user: { userId: 1, role: 'admin' },
    countyId: 11,
  }), (error) => error instanceof ApiError && error.statusCode === 404);
  assert.deepEqual(userByIdArgs, [10, 11]);
});

test('officer transaction lists are own-only and county-bound', async () => {
  const result = await invoke(transactionController.getTransactions, {
    query: {},
    user: { userId: 9, role: 'officer', wardId: 5 },
    countyId: 11,
  });

  assert.equal(result.status, 200);
  assert.equal(transactionListArgs[0], 11);
  assert.equal(transactionListArgs[1].officer_id, 9);
});

test('supervisor cannot read transactions outside their assigned ward', async () => {
  await assert.rejects(invoke(transactionController.getTransactions, {
    query: { wardId: '6' },
    user: { userId: 4, role: 'supervisor', wardId: 5 },
    countyId: 11,
  }), (error) => error instanceof ApiError && error.statusCode === 403);
});

test('transaction detail lookup receives the principal county scope', async () => {
  await assert.rejects(invoke(transactionController.getTransactionById, {
    params: { id: '123' },
    user: { userId: 9, role: 'officer' },
    countyId: 11,
  }), (error) => error instanceof ApiError && error.statusCode === 404);
  assert.deepEqual(transactionByIdArgs, [123, 11]);
});

test('service list and detail use the principal county even for county-wide roles', async () => {
  const list = await invoke(serviceController.getServices, {
    query: { page: '1', limit: '20' },
    user: { userId: 1, role: 'admin' },
    countyId: 11,
  });
  assert.equal(list.status, 200);
  assert.equal(serviceListArgs[0], 11);

  await assert.rejects(invoke(serviceController.getServiceById, {
    params: { id: '18' },
    user: { userId: 1, role: 'admin' },
    countyId: 11,
  }), (error) => error instanceof ApiError && error.statusCode === 404);
  assert.deepEqual(serviceByIdArgs, [18, 11]);
});

test('dashboard totals use county scope and narrow officers to their own rows', async () => {
  const result = await invoke(dashboardController.getDashboardSummary, {
    query: { period: 'week' },
    user: { userId: 9, role: 'officer', wardId: 5 },
    countyId: 11,
  });
  assert.equal(result.status, 200);
  assert.equal(revenueSummaryArgs[0], 11);
  assert.equal(revenueSummaryArgs[1].officer_id, 9);

  await invoke(dashboardController.getDashboardSummary, {
    query: { period: 'today' },
    user: { userId: 1, role: 'admin' },
    countyId: 11,
  });
  assert.equal(revenueSummaryArgs[0], 11);
  assert.equal(revenueSummaryArgs[1].officer_id, undefined);
  assert.equal(revenueSummaryArgs[1].ward_id, undefined);
});

test('sync status is scoped to both the active county and officer', async () => {
  const result = await invoke(syncController.getSyncQueueStatus, {
    user: { userId: 9, role: 'officer' },
    countyId: 11,
  });
  assert.equal(result.status, 200);
  assert.deepEqual(syncStatsArgs, [11, 9]);
});

test('transaction create takes tenant and officer scope from the active principal', async () => {
  serviceToReturn = { id: 18, is_active: true, amount_minor: '12550' };
  const result = await invoke(transactionController.createTransaction, {
    body: {
      clientTransactionId: '550e8400-e29b-41d4-a716-446655440000',
      serviceId: '18',
      amountMinor: 12550,
      currency: 'KES',
      paymentMethod: 'cash',
      countyId: '999',
      officerId: '999',
      wardId: '999',
      role: 'admin',
      paymentStatus: 'refunded',
    },
    user: { userId: 9, role: 'officer', wardId: 5 },
    countyId: 11,
    app: { get: () => null },
  });
  serviceToReturn = null;

  assert.equal(result.status, 201);
  assert.deepEqual(serviceByIdArgs, [18, 11]);
  assert.equal(createdTransactionData.countyId, 11);
  assert.equal(createdTransactionData.officerId, 9);
  assert.equal(createdTransactionData.wardId, 5);
  assert.equal(createdTransactionData.serviceId, 18);
  assert.equal(createdTransactionData.paymentStatus, 'completed');
});

test('ward model binds every lookup to the principal county', async () => {
  await wardModel.getWardById(5, 11);
  assert.match(wardQueries.at(-1).sql, /WHERE id = \$1 AND county_id = \$2/);
  assert.deepEqual(wardQueries.at(-1).params, [5, 11]);

  await wardModel.getWardsByCounty(11, { limit: 20, offset: 0 });
  assert.match(wardQueries.at(-1).sql, /WHERE county_id = \$1/);
  assert.deepEqual(wardQueries.at(-1).params, [11, 20, 0]);

  await wardModel.getWardCountByCounty(11);
  assert.match(wardQueries.at(-1).sql, /WHERE county_id = \$1/);
  assert.deepEqual(wardQueries.at(-1).params, [11]);
});
