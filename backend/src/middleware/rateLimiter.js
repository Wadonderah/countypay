const { createHmac } = require('node:crypto');
const { query } = require('../config/db');
const logger = require('../config/logger');
const { ApiError, asyncHandler } = require('./errorHandler');

let lastCleanupAt = 0;

const createRateLimiter = ({ name, windowSeconds, max, ipMax = max, includeIdentity = false }) => {
  const windowMs = windowSeconds * 1000;

  return asyncHandler(async (req, res, next) => {
    const secret = process.env.RATE_LIMIT_HASH_SECRET;
    if (!secret || Buffer.byteLength(secret, 'utf8') < 32) {
      throw new ApiError(503, 'Authentication protection is unavailable');
    }

    const now = Date.now();
    const windowStartMs = Math.floor(now / windowMs) * windowMs;
    const windowStart = new Date(windowStartMs);
    const expiresAt = new Date(windowStartMs + (windowMs * 2));
    const identity = includeIdentity
      ? String(req.body?.email || '').trim().toLowerCase()
      : '';
    const sourceIp = req.ip || req.socket.remoteAddress || 'unknown';
    const policies = [{
      limit: ipMax,
      hash: createHmac('sha256', secret).update(`${name}\nip\n${sourceIp}`).digest('hex'),
    }];
    if (includeIdentity && identity) {
      policies.push({
        limit: max,
        hash: createHmac('sha256', secret)
          .update(`${name}\nip-identity\n${sourceIp}\n${identity}`)
          .digest('hex'),
      });
    }

    const hitCounts = await Promise.all(policies.map(async (policy) => {
      const result = await query(
        `INSERT INTO auth_rate_limits (bucket_hash, window_start, hit_count, expires_at)
         VALUES ($1, $2, 1, $3)
         ON CONFLICT (bucket_hash, window_start)
         DO UPDATE SET hit_count = auth_rate_limits.hit_count + 1
         RETURNING hit_count`,
        [policy.hash, windowStart, expiresAt]
      );
      return { ...policy, count: Number(result.rows[0].hit_count) };
    }));
    const retryAfterSeconds = Math.max(1, Math.ceil((windowStartMs + windowMs - now) / 1000));

    res.setHeader('RateLimit-Limit', String(Math.min(...policies.map((policy) => policy.limit))));
    res.setHeader('RateLimit-Remaining', String(Math.max(0, Math.min(...hitCounts.map((entry) => entry.limit - entry.count)))));
    res.setHeader('RateLimit-Reset', String(Math.ceil((windowStartMs + windowMs) / 1000)));

    if (hitCounts.some((entry) => entry.count > entry.limit)) {
      res.setHeader('Retry-After', String(retryAfterSeconds));
      throw new ApiError(429, 'Too many requests. Please try again later.');
    }

    // Keep the shared counter table bounded without creating a separate worker.
    if (now - lastCleanupAt > 60_000) {
      lastCleanupAt = now;
      query('DELETE FROM auth_rate_limits WHERE expires_at < NOW()')
        .catch((error) => logger.warn('Expired rate limit cleanup failed', { code: error.code }));
      query(`DELETE FROM refresh_tokens expired
             WHERE expired.expires_at < NOW() - INTERVAL '30 days'
               AND NOT EXISTS (
                 SELECT 1 FROM refresh_tokens active
                 WHERE active.token_family_id = expired.token_family_id
                   AND active.revoked_at IS NULL AND active.expires_at > NOW()
               )`)
        .catch((error) => logger.warn('Expired session cleanup failed', { code: error.code }));
      query('DELETE FROM password_reset_tokens WHERE expires_at < NOW() - INTERVAL \'7 days\' OR used_at < NOW() - INTERVAL \'7 days\'')
        .catch((error) => logger.warn('Expired password reset cleanup failed', { code: error.code }));
    }

    next();
  });
};

module.exports = { createRateLimiter };
