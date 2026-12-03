-- Security and authentication controls for API v1.
-- Existing refresh sessions are invalidated intentionally: their tokens were
-- stored in plaintext and cannot be converted into hashed client secrets.

INSERT INTO audit_logs (county_id, user_id, action, entity_type, new_values)
SELECT u.county_id, u.id, 'auth.legacy_sessions.invalidated', 'session',
       jsonb_build_object('reason', 'plaintext refresh tokens removed by migration')
FROM users u
JOIN refresh_tokens rt ON rt.user_id = u.id
GROUP BY u.county_id, u.id;

DELETE FROM refresh_tokens;

ALTER TABLE refresh_tokens
    RENAME COLUMN token TO token_hash;

ALTER TABLE refresh_tokens
    ALTER COLUMN token_hash TYPE CHAR(64),
    ALTER COLUMN expires_at TYPE TIMESTAMPTZ
        USING expires_at AT TIME ZONE 'UTC',
    ALTER COLUMN created_at TYPE TIMESTAMPTZ
        USING created_at AT TIME ZONE 'UTC',
    ALTER COLUMN revoked_at TYPE TIMESTAMPTZ
        USING revoked_at AT TIME ZONE 'UTC',
    ADD COLUMN token_family_id UUID NOT NULL DEFAULT uuid_generate_v4(),
    ADD COLUMN replaced_by_hash CHAR(64),
    ADD CONSTRAINT refresh_tokens_hash_format
        CHECK (token_hash ~ '^[0-9a-f]{64}$'),
    ADD CONSTRAINT refresh_tokens_replaced_hash_format
        CHECK (replaced_by_hash IS NULL OR replaced_by_hash ~ '^[0-9a-f]{64}$');

CREATE INDEX refresh_tokens_active_family_idx
    ON refresh_tokens (token_family_id, expires_at)
    WHERE revoked_at IS NULL;

DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM users GROUP BY LOWER(email) HAVING COUNT(*) > 1
    ) THEN
        RAISE EXCEPTION 'Cannot apply 003: duplicate emails differ only by case';
    END IF;
END;
$$;

CREATE UNIQUE INDEX users_email_case_insensitive_unique
    ON users (LOWER(email));

ALTER TABLE users
    ADD COLUMN auth_version INTEGER NOT NULL DEFAULT 0
        CHECK (auth_version >= 0);

CREATE TABLE password_reset_tokens (
    token_hash CHAR(64) PRIMARY KEY
        CHECK (token_hash ~ '^[0-9a-f]{64}$'),
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    expires_at TIMESTAMPTZ NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    used_at TIMESTAMPTZ
);

CREATE INDEX password_reset_tokens_user_created_idx
    ON password_reset_tokens (user_id, created_at DESC);
CREATE INDEX password_reset_tokens_expiry_idx
    ON password_reset_tokens (expires_at);

-- Shared PostgreSQL-backed auth throttling works across API replicas and stores
-- only HMAC digests, never raw IP addresses or email addresses.
CREATE TABLE auth_rate_limits (
    bucket_hash CHAR(64) NOT NULL
        CHECK (bucket_hash ~ '^[0-9a-f]{64}$'),
    window_start TIMESTAMPTZ NOT NULL,
    hit_count INTEGER NOT NULL CHECK (hit_count > 0),
    expires_at TIMESTAMPTZ NOT NULL,
    PRIMARY KEY (bucket_hash, window_start)
);

CREATE INDEX auth_rate_limits_expiry_idx ON auth_rate_limits (expires_at);
