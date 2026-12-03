const test = require('node:test');
const assert = require('node:assert/strict');
const Module = require('node:module');

const { parseTrustProxy, validateRuntimeEnvironment } = require('../src/config/environment');
const { passwordPolicyError } = require('../src/utils/passwordPolicy');

const mockModule = (requestPath, exportsValue) => {
  const filename = require.resolve(requestPath);
  const mocked = new Module(filename);
  mocked.filename = filename;
  mocked.loaded = true;
  mocked.exports = exportsValue;
  require.cache[filename] = mocked;
};

let principal;
let queriedSql;
mockModule('../src/config/logger', {
  debug() {}, info() {}, warn() {}, error() {},
});
mockModule('../src/config/db', {
  query: async (sql) => {
    queriedSql = sql;
    return { rows: principal ? [principal] : [] };
  },
});
mockModule('../src/config/jwt', {
  verifyAccessToken: () => ({ userId: 7, role: 'admin', countyId: 999, authVersion: 2 }),
  extractTokenFromHeader: (header) => header?.startsWith('Bearer ') ? header.slice(7) : null,
});

const { authenticate } = require('../src/middleware/auth');
const { requireRole } = require('../src/middleware/roleGuard');
const ApiError = require('../src/middleware/errorHandler').ApiError;

const baseEnvironment = {
  NODE_ENV: 'development',
  DB_HOST: 'localhost',
  DB_PORT: '5432',
  DB_NAME: 'countypay_dev',
  DB_USER: 'countypay_app',
  DB_PASSWORD: 'local-database-secret',
  DB_SSL: 'false',
  JWT_ACCESS_SECRET: 'A'.repeat(48),
  RATE_LIMIT_HASH_SECRET: 'B'.repeat(48),
  JWT_ACCESS_EXPIRY: '15m',
  REFRESH_TOKEN_TTL_SECONDS: '604800',
  TRUST_PROXY: 'false',
};

test('runtime configuration accepts secure development and production settings', () => {
  assert.equal(validateRuntimeEnvironment(baseEnvironment).nodeEnv, 'development');
  const production = {
    ...baseEnvironment,
    NODE_ENV: 'production',
    DB_PASSWORD: 'P'.repeat(32),
    DB_SSL: 'true',
    TRUST_PROXY: 'false',
    ALLOWED_ORIGINS: 'https://app.countypay.go.ke',
    EMAIL_API_URL: 'https://mailer.countypay.go.ke/send',
    EMAIL_API_KEY: 'K'.repeat(40),
    EMAIL_FROM: 'no-reply@countypay.go.ke',
    PASSWORD_RESET_URL: 'https://app.countypay.go.ke/reset',
  };
  assert.equal(validateRuntimeEnvironment(production).nodeEnv, 'production');
});

test('runtime configuration rejects missing secrets, weak production transport, and wildcard origins', () => {
  assert.throws(() => validateRuntimeEnvironment({ ...baseEnvironment, DB_PASSWORD: '' }), /DB_PASSWORD is required/);
  assert.throws(() => validateRuntimeEnvironment({
    ...baseEnvironment,
    JWT_ACCESS_SECRET: baseEnvironment.RATE_LIMIT_HASH_SECRET,
  }), /must be different/);
  const production = {
    ...baseEnvironment,
    NODE_ENV: 'production',
    DB_PASSWORD: 'P'.repeat(32),
    DB_SSL: 'true',
    TRUST_PROXY: 'false',
    ALLOWED_ORIGINS: '*',
    EMAIL_API_URL: 'https://mailer.countypay.go.ke/send',
    EMAIL_API_KEY: 'K'.repeat(40),
    EMAIL_FROM: 'no-reply@countypay.go.ke',
    PASSWORD_RESET_URL: 'https://app.countypay.go.ke/reset',
  };
  assert.throws(() => validateRuntimeEnvironment(production), /wildcard/);
  assert.throws(() => validateRuntimeEnvironment({ ...production, DB_SSL: 'false' }), /DB_SSL=true/);
});

test('proxy trust accepts only explicit boolean or positive hop count', () => {
  assert.equal(parseTrustProxy('false'), false);
  assert.equal(parseTrustProxy('true'), true);
  assert.equal(parseTrustProxy('2'), 2);
  assert.throws(() => parseTrustProxy('1.1.1.1'), /TRUST_PROXY/);
});

test('password policy rejects short, common, and bcrypt-overflow passwords', () => {
  assert.match(passwordPolicyError('short'), /12 characters/);
  assert.match(passwordPolicyError('Password123!'), /common password/);
  assert.match(passwordPolicyError('A'.repeat(73)), /72 UTF-8 bytes/);
  assert.equal(passwordPolicyError('R3venue#Secure2026'), null);
});

test('authentication takes role and county from the active database principal', async () => {
  principal = {
    id: 7,
    email: 'officer@county.go.ke',
    role: 'officer',
    county_id: 12,
    ward_id: 4,
    is_active: true,
    auth_version: 2,
  };
  const req = { headers: { authorization: 'Bearer token' } };
  let nextError;
  await new Promise((resolve) => authenticate(req, {}, (error) => {
    nextError = error;
    resolve();
  }));

  assert.equal(nextError, undefined);
  assert.equal(req.user.role, 'officer');
  assert.equal(req.user.countyId, 12);
  assert.equal(req.user.wardId, 4);
  assert.match(queriedSql, /WHERE id = \$1/);
});

test('authentication rejects disabled users and stale access-token versions', async () => {
  for (const authVersion of [2, 3]) {
    principal = {
      id: 7,
      email: 'officer@county.go.ke',
      role: 'officer',
      county_id: 12,
      ward_id: 4,
      is_active: authVersion === 2 ? false : true,
      auth_version: authVersion,
    };
    let nextError;
    await new Promise((resolve) => authenticate(
      { headers: { authorization: 'Bearer token' } },
      {},
      (error) => { nextError = error; resolve(); }
    ));
    assert.ok(nextError instanceof ApiError);
    assert.equal(nextError.statusCode, 401);
  }
});

test('role guard enforces the declared role allowlist and supports county admin', () => {
  let error;
  requireRole(['cfo', 'admin'])({ user: { userId: 7, role: 'officer' }, method: 'GET', path: '/users' }, {}, (value) => {
    error = value;
  });
  assert.equal(error.statusCode, 403);

  let passed = false;
  requireRole(['cfo', 'admin'])({ user: { userId: 7, role: 'admin' }, method: 'GET', path: '/users' }, {}, (value) => {
    assert.equal(value, undefined);
    passed = true;
  });
  assert.equal(passed, true);
});
