const { createHash, randomBytes, randomUUID } = require('node:crypto');
const UserModel = require('../models/User');
const { generateAccessToken, decodeToken } = require('../config/jwt');
const { ApiError, asyncHandler } = require('../middleware/errorHandler');
const { query, transaction } = require('../config/db');
const { recordAuditEvent, auditContext } = require('../models/AuditLog');
const { passwordPolicyError } = require('../utils/passwordPolicy');
const { sendEmail } = require('../services/emailService');
const logger = require('../config/logger');
const { toApiUser } = require('../utils/apiSerializers');

const sha256 = (value) => createHash('sha256').update(value, 'utf8').digest('hex');
const refreshTtlSeconds = () => Number(process.env.REFRESH_TOKEN_TTL_SECONDS || 604800);

const createTokenPair = (user) => {
  const tokenPayload = {
    userId: user.id,
    email: user.email,
    role: user.role,
    countyId: user.county_id,
    wardId: user.ward_id,
    authVersion: user.auth_version,
  };
  const accessToken = generateAccessToken(tokenPayload);
  const decodedAccessToken = decodeToken(accessToken);
  if (!decodedAccessToken?.exp) throw new ApiError(500, 'Could not create access token');

  return {
    accessToken,
    accessTokenExpiresAt: new Date(decodedAccessToken.exp * 1000).toISOString(),
    refreshToken: randomBytes(32).toString('base64url'),
    refreshTokenExpiresAt: new Date(Date.now() + refreshTtlSeconds() * 1000),
  };
};

const login = asyncHandler(async (req, res) => {
  const email = String(req.body.email || '').trim().toLowerCase();
  const password = req.body.password;
  if (typeof password !== 'string' || Buffer.byteLength(password, 'utf8') > 72) {
    throw new ApiError(401, 'Invalid email or password');
  }

  const user = await UserModel.getUserByEmail(email);
  const passwordHash = user?.is_active
    ? user.password_hash
    : await UserModel.getDummyPasswordHash();
  const isPasswordValid = await UserModel.verifyPassword(password, passwordHash);
  if (!user || !user.is_active || !isPasswordValid) {
    throw new ApiError(401, 'Invalid email or password');
  }

  const tokens = createTokenPair(user);
  const tokenFamilyId = randomUUID();
  await transaction(async (client) => {
    await client.query(
      `INSERT INTO refresh_tokens (user_id, token_hash, token_family_id, expires_at, created_at)
       VALUES ($1, $2, $3, $4, NOW())`,
      [user.id, sha256(tokens.refreshToken), tokenFamilyId, tokens.refreshTokenExpiresAt]
    );
    await client.query('UPDATE users SET last_login = NOW() WHERE id = $1', [user.id]);
    await recordAuditEvent(auditContext(req, {
      countyId: user.county_id,
      userId: user.id,
      action: 'auth.login.succeeded',
      entityType: 'session',
      newValues: { role: user.role },
    }), client);
  });

  res.json({
    success: true,
    data: {
      user: toApiUser(user),
      tokens: {
        accessToken: tokens.accessToken,
        refreshToken: tokens.refreshToken,
        accessTokenExpiresAt: tokens.accessTokenExpiresAt,
      },
    },
  });
});

const refreshAccessToken = asyncHandler(async (req, res) => {
  const rawRefreshToken = req.body.refreshToken;
  if (typeof rawRefreshToken !== 'string'
      || rawRefreshToken.length < 40
      || rawRefreshToken.length > 256) {
    throw new ApiError(401, 'Invalid or expired refresh token');
  }

  const oldTokenHash = sha256(rawRefreshToken);
  const outcome = await transaction(async (client) => {
    const result = await client.query(
      `SELECT rt.id AS refresh_id, rt.user_id, rt.token_family_id,
              rt.expires_at, rt.revoked_at, u.email, u.role,
              u.county_id, u.ward_id, u.is_active, u.auth_version
       FROM refresh_tokens rt
       JOIN users u ON u.id = rt.user_id
       WHERE rt.token_hash = $1
       FOR UPDATE OF rt`,
      [oldTokenHash]
    );
    const session = result.rows[0];
    if (!session) return { invalid: true };

    if (session.revoked_at) {
      await client.query(
        `UPDATE refresh_tokens SET revoked_at = COALESCE(revoked_at, NOW())
         WHERE token_family_id = $1`,
        [session.token_family_id]
      );
      await recordAuditEvent(auditContext(req, {
        countyId: session.county_id,
        userId: session.user_id,
        action: 'auth.refresh.reuse_detected',
        entityType: 'session',
        newValues: { sessionRevoked: true },
      }), client);
      return { invalid: true, reuseDetected: true };
    }

    if (new Date(session.expires_at).getTime() <= Date.now() || !session.is_active) {
      await client.query(
        `UPDATE refresh_tokens SET revoked_at = COALESCE(revoked_at, NOW())
         WHERE token_family_id = $1`,
        [session.token_family_id]
      );
      return { invalid: true };
    }

    const user = {
      id: session.user_id,
      email: session.email,
      role: session.role,
      county_id: session.county_id,
      ward_id: session.ward_id,
      auth_version: session.auth_version,
    };
    const tokens = createTokenPair(user);
    const nextHash = sha256(tokens.refreshToken);
    await client.query(
      `UPDATE refresh_tokens
       SET revoked_at = NOW(), replaced_by_hash = $1
       WHERE id = $2 AND revoked_at IS NULL`,
      [nextHash, session.refresh_id]
    );
    await client.query(
      `INSERT INTO refresh_tokens (user_id, token_hash, token_family_id, expires_at, created_at)
       VALUES ($1, $2, $3, $4, NOW())`,
      [session.user_id, nextHash, session.token_family_id, tokens.refreshTokenExpiresAt]
    );
    await recordAuditEvent(auditContext(req, {
      countyId: session.county_id,
      userId: session.user_id,
      action: 'auth.refresh.rotated',
      entityType: 'session',
    }), client);
    return { tokens };
  });

  if (!outcome.tokens) throw new ApiError(401, 'Invalid or expired refresh token');
  res.json({
    success: true,
    data: {
      tokens: {
        accessToken: outcome.tokens.accessToken,
        refreshToken: outcome.tokens.refreshToken,
        accessTokenExpiresAt: outcome.tokens.accessTokenExpiresAt,
      },
    },
  });
});

const logout = asyncHandler(async (req, res) => {
  const rawRefreshToken = req.body.refreshToken;
  if (typeof rawRefreshToken !== 'string'
      || rawRefreshToken.length < 40
      || rawRefreshToken.length > 256) {
    throw new ApiError(400, 'refreshToken is required');
  }

  const tokenHash = sha256(rawRefreshToken);
  await transaction(async (client) => {
    const result = await client.query(
      `SELECT token_family_id FROM refresh_tokens
       WHERE token_hash = $1 AND user_id = $2 FOR UPDATE`,
      [tokenHash, req.user.userId]
    );
    if (result.rows.length === 0) return;
    const familyId = result.rows[0].token_family_id;
    await client.query(
      `UPDATE refresh_tokens SET revoked_at = COALESCE(revoked_at, NOW())
       WHERE token_family_id = $1`,
      [familyId]
    );
    await recordAuditEvent(auditContext(req, {
      action: 'auth.logout',
      entityType: 'session',
      newValues: { sessionRevoked: true },
    }), client);
  });

  res.json({ success: true, data: { message: 'Logout successful' } });
});

const getCurrentUser = asyncHandler(async (req, res) => {
  const user = await UserModel.getUserById(req.user.userId, req.user.countyId);
  if (!user || !user.is_active) throw new ApiError(404, 'User not found');
  res.json({ success: true, data: { user: toApiUser(user) } });
});

const changePassword = asyncHandler(async (req, res) => {
  const { currentPassword, newPassword } = req.body;
  if (typeof currentPassword !== 'string' || Buffer.byteLength(currentPassword, 'utf8') > 72) {
    throw new ApiError(401, 'Current password is incorrect');
  }
  const passwordError = passwordPolicyError(newPassword);
  if (passwordError) throw new ApiError(400, passwordError);

  const user = await UserModel.getUserByEmail(req.user.email);
  if (!user || !await UserModel.verifyPassword(currentPassword, user.password_hash)) {
    throw new ApiError(401, 'Current password is incorrect');
  }
  if (currentPassword === newPassword) {
    throw new ApiError(400, 'New password must be different from the current password');
  }

  const passwordHash = await UserModel.hashPassword(newPassword);
  await transaction(async (client) => {
    const updated = await client.query(
      `UPDATE users SET password_hash = $1, auth_version = auth_version + 1, updated_at = NOW()
       WHERE id = $2 AND county_id = $3 AND password_hash = $4`,
      [passwordHash, user.id, user.county_id, user.password_hash]
    );
    if (updated.rowCount !== 1) {
      throw new ApiError(409, 'Password changed during this request. Sign in and try again.');
    }
    await client.query(
      `UPDATE refresh_tokens SET revoked_at = COALESCE(revoked_at, NOW())
       WHERE user_id = $1`,
      [user.id]
    );
    await client.query(
      'UPDATE password_reset_tokens SET used_at = COALESCE(used_at, NOW()) WHERE user_id = $1',
      [user.id]
    );
    await recordAuditEvent(auditContext(req, {
      action: 'auth.password.changed',
      entityType: 'user',
      entityId: user.id,
    }), client);
  });

  res.json({ success: true, data: { message: 'Password changed. Sign in again.' } });
});

const forgotPassword = asyncHandler(async (req, res) => {
  const requestStartedAt = Date.now();
  const email = String(req.body.email || '').trim().toLowerCase();
  const user = await UserModel.getUserByEmail(email);
  if (user?.is_active) {
    const rawToken = randomBytes(32).toString('base64url');
    const tokenHash = sha256(rawToken);
    await transaction(async (client) => {
      await client.query(
        'UPDATE password_reset_tokens SET used_at = COALESCE(used_at, NOW()) WHERE user_id = $1 AND used_at IS NULL',
        [user.id]
      );
      await client.query(
        `INSERT INTO password_reset_tokens (token_hash, user_id, expires_at, created_at)
         VALUES ($1, $2, NOW() + INTERVAL '1 hour', NOW())`,
        [tokenHash, user.id]
      );
      await recordAuditEvent({
        countyId: user.county_id,
        userId: user.id,
        action: 'auth.password_reset.requested',
        entityType: 'user',
        entityId: user.id,
      }, client);
    });

    try {
      if (!process.env.PASSWORD_RESET_URL) {
        await query('UPDATE password_reset_tokens SET used_at = NOW() WHERE token_hash = $1', [tokenHash]);
      } else {
        const resetUrl = new URL(process.env.PASSWORD_RESET_URL);
        resetUrl.searchParams.set('token', rawToken);
        void sendEmail({
          to: user.email,
          subject: 'Reset your CountyPay password',
          text: `Use this single-use link within one hour to reset your password: ${resetUrl.toString()}`,
        }).then(async (delivered) => {
          if (!delivered) {
            await query('UPDATE password_reset_tokens SET used_at = NOW() WHERE token_hash = $1', [tokenHash]);
          }
        }).catch(async (error) => {
          await query('UPDATE password_reset_tokens SET used_at = NOW() WHERE token_hash = $1', [tokenHash])
            .catch((cleanupError) => logger.error('Reset token cleanup failed', { code: cleanupError.code }));
          logger.error('Password reset email delivery failed', { code: error.code });
        });
      }
    } catch (error) {
      await query('UPDATE password_reset_tokens SET used_at = NOW() WHERE token_hash = $1', [tokenHash]);
      logger.error('Password reset could not be queued', { code: error.code });
    }
  }

  const remainingPadding = 200 - (Date.now() - requestStartedAt);
  if (remainingPadding > 0) await new Promise((resolve) => setTimeout(resolve, remainingPadding));

  // The same response is returned for known, unknown, and inactive accounts.
  res.status(202).json({
    success: true,
    data: { message: 'If the account exists, password reset instructions will be sent.' },
  });
});

const resetPassword = asyncHandler(async (req, res) => {
  const { token, newPassword } = req.body;
  const passwordError = passwordPolicyError(newPassword);
  if (passwordError) throw new ApiError(400, passwordError);
  if (typeof token !== 'string' || token.length < 40 || token.length > 256) {
    throw new ApiError(400, 'Reset token is invalid or expired');
  }

  const tokenHash = sha256(token);
  const passwordHash = await UserModel.hashPassword(newPassword);
  const applied = await transaction(async (client) => {
    const result = await client.query(
      `SELECT prt.user_id, u.county_id, u.is_active
       FROM password_reset_tokens prt
       JOIN users u ON u.id = prt.user_id
       WHERE prt.token_hash = $1 AND prt.expires_at > NOW() AND prt.used_at IS NULL
       FOR UPDATE OF prt`,
      [tokenHash]
    );
    const resetRequest = result.rows[0];
    if (!resetRequest || !resetRequest.is_active) return false;

    await client.query(
      'UPDATE users SET password_hash = $1, auth_version = auth_version + 1, updated_at = NOW() WHERE id = $2 AND county_id = $3',
      [passwordHash, resetRequest.user_id, resetRequest.county_id]
    );
    await client.query(
      'UPDATE password_reset_tokens SET used_at = NOW() WHERE token_hash = $1',
      [tokenHash]
    );
    await client.query(
      `UPDATE refresh_tokens SET revoked_at = COALESCE(revoked_at, NOW())
       WHERE user_id = $1`,
      [resetRequest.user_id]
    );
    await recordAuditEvent({
      countyId: resetRequest.county_id,
      userId: resetRequest.user_id,
      action: 'auth.password_reset.completed',
      entityType: 'user',
      entityId: resetRequest.user_id,
    }, client);
    return true;
  });

  if (!applied) throw new ApiError(400, 'Reset token is invalid or expired');
  res.json({ success: true, data: { message: 'Password reset successfully. Sign in again.' } });
});

module.exports = {
  login,
  refreshAccessToken,
  logout,
  getCurrentUser,
  changePassword,
  forgotPassword,
  resetPassword,
};
