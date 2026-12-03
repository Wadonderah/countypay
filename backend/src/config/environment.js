const DEFAULT_DEVELOPMENT_ORIGINS = [
  'http://localhost:3000',
  'http://localhost:8080',
  'http://localhost:5000',
  'http://127.0.0.1:3000',
  'http://127.0.0.1:8080',
  'http://127.0.0.1:5000',
];

const isPlaceholder = (value) => /change.?me|replace.?me|your[_-]|example/i.test(value);

const parseTrustProxy = (value = 'false') => {
  if (value === 'true') return true;
  if (value === 'false' || value === '') return false;
  if (/^[1-9][0-9]*$/.test(value)) return Number(value);
  throw new Error('TRUST_PROXY must be true, false, or a positive hop count');
};

const parseOrigins = (env = process.env) => {
  const configured = (env.ALLOWED_ORIGINS || '')
    .split(',')
    .map((origin) => origin.trim())
    .filter(Boolean);
  return configured.length > 0 ? configured : DEFAULT_DEVELOPMENT_ORIGINS;
};

const validateRuntimeEnvironment = (env = process.env) => {
  const errors = [];
  const nodeEnv = env.NODE_ENV || 'development';
  if (!['development', 'test', 'production'].includes(nodeEnv)) {
    errors.push('NODE_ENV must be development, test, or production');
  }

  for (const key of ['DB_HOST', 'DB_NAME', 'DB_USER', 'DB_PASSWORD']) {
    if (!env[key]?.trim()) errors.push(`${key} is required`);
  }
  const port = Number(env.DB_PORT);
  if (!Number.isInteger(port) || port < 1 || port > 65535) {
    errors.push('DB_PORT must be an integer between 1 and 65535');
  }

  for (const key of ['JWT_ACCESS_SECRET', 'RATE_LIMIT_HASH_SECRET']) {
    const value = env[key] || '';
    if (Buffer.byteLength(value, 'utf8') < 32 || isPlaceholder(value)) {
      errors.push(`${key} must be a non-placeholder secret of at least 32 bytes`);
    }
  }
  if (env.JWT_ACCESS_SECRET && env.JWT_ACCESS_SECRET === env.RATE_LIMIT_HASH_SECRET) {
    errors.push('JWT_ACCESS_SECRET and RATE_LIMIT_HASH_SECRET must be different');
  }
  if (env.DB_SSL !== undefined && !['true', 'false'].includes(env.DB_SSL)) {
    errors.push('DB_SSL must be true or false');
  }

  try {
    parseTrustProxy(env.TRUST_PROXY);
  } catch (error) {
    errors.push(error.message);
  }

  const allowedOrigins = parseOrigins(env);
  if (allowedOrigins.some((origin) => origin === '*')) {
    errors.push('ALLOWED_ORIGINS must not contain a wildcard');
  }
  for (const origin of allowedOrigins) {
    try {
      const parsed = new URL(origin);
      if (parsed.origin !== origin || (nodeEnv === 'production' && parsed.protocol !== 'https:')) {
        errors.push(`ALLOWED_ORIGINS contains an invalid origin: ${origin}`);
      }
    } catch {
      errors.push(`ALLOWED_ORIGINS contains an invalid origin: ${origin}`);
    }
  }

  if (nodeEnv === 'production') {
    if (env.DB_SSL !== 'true') errors.push('DB_SSL=true is required in production');
    if (!env.ALLOWED_ORIGINS?.trim()) errors.push('ALLOWED_ORIGINS is required in production');
    if (env.TRUST_PROXY === undefined) errors.push('TRUST_PROXY must be explicitly configured in production');
    for (const key of ['EMAIL_API_URL', 'EMAIL_API_KEY', 'EMAIL_FROM', 'PASSWORD_RESET_URL']) {
      if (!env[key]?.trim() || isPlaceholder(env[key])) errors.push(`${key} is required in production`);
    }
    if (env.DB_PASSWORD && (env.DB_PASSWORD.length < 16 || isPlaceholder(env.DB_PASSWORD))) {
      errors.push('DB_PASSWORD must be a non-placeholder value of at least 16 characters in production');
    }
    for (const key of ['EMAIL_API_URL', 'PASSWORD_RESET_URL']) {
      if (!env[key]) continue;
      try {
        if (new URL(env[key]).protocol !== 'https:') errors.push(`${key} must use HTTPS in production`);
      } catch {
        errors.push(`${key} must be a valid HTTPS URL in production`);
      }
    }
  }

  const refreshTokenTtlSeconds = Number(env.REFRESH_TOKEN_TTL_SECONDS || 604800);
  if (!Number.isInteger(refreshTokenTtlSeconds)
      || refreshTokenTtlSeconds < 300
      || refreshTokenTtlSeconds > 60 * 60 * 24 * 30) {
    errors.push('REFRESH_TOKEN_TTL_SECONDS must be between 300 and 2592000');
  }

  const accessExpiry = env.JWT_ACCESS_EXPIRY || '15m';
  const accessExpiryMatch = /^([1-9][0-9]*)(s|m|h)$/.exec(accessExpiry);
  const accessExpirySeconds = accessExpiryMatch
    ? Number(accessExpiryMatch[1]) * ({ s: 1, m: 60, h: 3600 }[accessExpiryMatch[2]])
    : NaN;
  if (!Number.isInteger(accessExpirySeconds) || accessExpirySeconds < 60 || accessExpirySeconds > 1800) {
    errors.push('JWT_ACCESS_EXPIRY must be between 60 and 1800 seconds');
  }

  if (env.PORT !== undefined) {
    const portValue = Number(env.PORT);
    if (!Number.isInteger(portValue) || portValue < 1 || portValue > 65535) {
      errors.push('PORT must be an integer between 1 and 65535');
    }
  }

  for (const key of ['DB_POOL_MIN', 'DB_POOL_MAX']) {
    if (env[key] === undefined) continue;
    const poolSize = Number(env[key]);
    if (!Number.isInteger(poolSize) || poolSize < 1 || poolSize > 100) {
      errors.push(`${key} must be an integer between 1 and 100`);
    }
  }
  if (env.DB_POOL_MIN && env.DB_POOL_MAX && Number(env.DB_POOL_MIN) > Number(env.DB_POOL_MAX)) {
    errors.push('DB_POOL_MIN must not exceed DB_POOL_MAX');
  }

  if (nodeEnv === 'production' && env.EMAIL_FROM
      && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(env.EMAIL_FROM)) {
    errors.push('EMAIL_FROM must be a valid email address');
  }

  if (errors.length > 0) {
    throw new Error(`Invalid runtime configuration:\n- ${errors.join('\n- ')}`);
  }

  return { nodeEnv, allowedOrigins, trustProxy: parseTrustProxy(env.TRUST_PROXY) };
};

module.exports = {
  DEFAULT_DEVELOPMENT_ORIGINS,
  parseTrustProxy,
  parseOrigins,
  validateRuntimeEnvironment,
};
