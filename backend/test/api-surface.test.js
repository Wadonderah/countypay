const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const repoRoot = path.resolve(__dirname, '../..');
const contract = fs.readFileSync(path.join(repoRoot, 'docs/architecture/api_contract_v1.yaml'), 'utf8');
const source = (relativePath) => fs.readFileSync(path.join(repoRoot, relativePath), 'utf8');

const registeredOperations = [
  ['POST', '/auth/login', 'backend/src/routes/auth.js', '/login'],
  ['POST', '/auth/refresh', 'backend/src/routes/auth.js', '/refresh'],
  ['POST', '/auth/logout', 'backend/src/routes/auth.js', '/logout'],
  ['GET', '/auth/me', 'backend/src/routes/auth.js', '/me'],
  ['POST', '/auth/change-password', 'backend/src/routes/auth.js', '/change-password'],
  ['POST', '/auth/forgot-password', 'backend/src/routes/auth.js', '/forgot-password'],
  ['POST', '/auth/password-reset', 'backend/src/routes/auth.js', '/password-reset'],
  ['GET', '/users', 'backend/src/routes/users.js', '/'],
  ['GET', '/users/{userId}', 'backend/src/routes/users.js', '/:userId'],
  ['GET', '/wards', 'backend/src/routes/wards.js', '/'],
  ['GET', '/wards/{wardId}', 'backend/src/routes/wards.js', '/:id'],
  ['GET', '/services', 'backend/src/routes/services.js', '/'],
  ['GET', '/services/{serviceId}', 'backend/src/routes/services.js', '/:id'],
  ['GET', '/transactions', 'backend/src/routes/transactions.js', '/'],
  ['POST', '/transactions', 'backend/src/routes/transactions.js', '/'],
  ['GET', '/transactions/{transactionId}', 'backend/src/routes/transactions.js', '/:id'],
  ['POST', '/sync/batch', 'backend/src/routes/sync.js', '/batch'],
  ['GET', '/dashboard/summary', 'backend/src/routes/dashboard.js', '/summary'],
];

const escapeRegExp = (value) => value.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');

const getOpenApiPathBlock = (specPath) => {
  const header = `  ${specPath}:`;
  const start = contract.indexOf(header);
  if (start < 0) return '';
  const remaining = contract.slice(start + header.length);
  const nextPath = remaining.search(/^ {2}\/[^\r\n]*:\s*$/m);
  return nextPath < 0 ? remaining : remaining.slice(0, nextPath);
};

test('every currently mounted v1 route has a matching documented path and method', () => {
  for (const [method, specPath, routeFile, routePath] of registeredOperations) {
    const sourcePattern = new RegExp(`router\\.${method.toLowerCase()}\\(\\s*['"]${escapeRegExp(routePath)}['"]`);
    assert.match(source(routeFile), sourcePattern, `${method} ${routeFile} ${routePath} is not mounted`);
    const pathBlock = getOpenApiPathBlock(specPath);
    assert.notEqual(pathBlock, '', `${specPath} is missing from OpenAPI`);
    assert.match(pathBlock, new RegExp(`^    ${method.toLowerCase()}:`, 'm'), `${method} ${specPath} is missing from OpenAPI`);
  }
});

test('public registration, client payment-status changes, and admin mutation routes stay disabled', () => {
  assert.doesNotMatch(source('backend/src/routes/auth.js'), /router\.post\(\s*['"]\/register['"]/);
  assert.doesNotMatch(source('backend/src/routes/transactions.js'), /router\.(?:post|patch|put)\(\s*['"]\/[^'"]*status/);
  for (const file of ['backend/src/routes/users.js', 'backend/src/routes/services.js']) {
    assert.doesNotMatch(source(file), /router\.(?:post|put|patch|delete)\(/);
  }
});
