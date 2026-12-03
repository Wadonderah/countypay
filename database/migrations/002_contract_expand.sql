-- CountyPay API v1 contract expansion.
--
-- This is an additive compatibility migration. It keeps the existing numeric
-- primary keys and legacy DECIMAL/status columns while new application code is
-- rolled out. The triggers synchronize legacy and contract columns until a
-- later cleanup migration removes the old columns.
--
-- Apply through the migration runner in a maintenance window. The preflight
-- intentionally aborts if existing records cross county boundaries; repair
-- those rows explicitly before retrying. This migration does not delete or
-- reinterpret historical timestamps.

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Refuse to enforce county-consistent references over already inconsistent
-- data. These checks are also useful diagnostics if this migration rolls back.
DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM users u
        JOIN wards w ON w.id = u.ward_id
        WHERE u.county_id <> w.county_id
    ) THEN
        RAISE EXCEPTION 'Cannot apply 002: users reference a ward in another county';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM transactions t
        JOIN users u ON u.id = t.officer_id
        WHERE t.county_id <> u.county_id
    ) THEN
        RAISE EXCEPTION 'Cannot apply 002: transactions reference an officer in another county';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM transactions t
        JOIN wards w ON w.id = t.ward_id
        WHERE t.county_id <> w.county_id
    ) THEN
        RAISE EXCEPTION 'Cannot apply 002: transactions reference a ward in another county';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM transactions t
        JOIN revenue_services s ON s.id = t.service_id
        WHERE t.county_id <> s.county_id
    ) THEN
        RAISE EXCEPTION 'Cannot apply 002: transactions reference a service in another county';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM sync_queue q
        JOIN transactions t ON t.id = q.transaction_id
        WHERE q.county_id <> t.county_id
    ) THEN
        RAISE EXCEPTION 'Cannot apply 002: sync queue entries reference a transaction in another county';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM transactions
        WHERE amount <= 0
    ) THEN
        RAISE EXCEPTION 'Cannot apply 002: transactions contain a non-positive amount';
    END IF;
END;
$$;

-- Keep the old two-decimal amount columns through the application cutover.
ALTER TABLE revenue_services
    ADD COLUMN amount_minor BIGINT;

ALTER TABLE revenue_services
    ADD COLUMN currency CHAR(3) NOT NULL DEFAULT 'KES';

UPDATE revenue_services
SET amount_minor = ROUND(amount * 100)::BIGINT
WHERE amount_minor IS NULL;

ALTER TABLE revenue_services
    ALTER COLUMN amount_minor SET NOT NULL,
    ADD CONSTRAINT revenue_services_amount_minor_nonnegative
        CHECK (amount_minor >= 0),
    ADD CONSTRAINT revenue_services_currency_kes
        CHECK (currency = 'KES');

ALTER TABLE transactions
    ADD COLUMN client_transaction_id UUID,
    ADD COLUMN amount_minor BIGINT,
    ADD COLUMN currency CHAR(3) NOT NULL DEFAULT 'KES',
    ADD COLUMN payment_status VARCHAR(20),
    ADD COLUMN sync_status VARCHAR(20) NOT NULL DEFAULT 'synced',
    ADD COLUMN recorded_at TIMESTAMPTZ,
    ADD COLUMN received_at TIMESTAMPTZ;

UPDATE transactions
SET client_transaction_id = uuid_generate_v4(),
    amount_minor = ROUND(amount * 100)::BIGINT,
    payment_status = status
WHERE client_transaction_id IS NULL
   OR amount_minor IS NULL
   OR payment_status IS NULL;

ALTER TABLE transactions
    ALTER COLUMN client_transaction_id SET DEFAULT uuid_generate_v4(),
    ALTER COLUMN client_transaction_id SET NOT NULL,
    ALTER COLUMN amount_minor SET NOT NULL,
    ALTER COLUMN payment_status SET NOT NULL,
    ALTER COLUMN received_at SET DEFAULT CURRENT_TIMESTAMP,
    ALTER COLUMN recorded_at SET DEFAULT CURRENT_TIMESTAMP,
    ALTER COLUMN status DROP DEFAULT,
    ADD CONSTRAINT transactions_client_transaction_id_unique
        UNIQUE (client_transaction_id),
    ADD CONSTRAINT transactions_amount_minor_positive
        CHECK (amount_minor > 0),
    ADD CONSTRAINT transactions_currency_kes
        CHECK (currency = 'KES'),
    ADD CONSTRAINT transactions_payment_status_valid
        CHECK (payment_status IN ('pending', 'completed', 'failed', 'cancelled', 'disputed', 'reversed', 'refunded')),
    ADD CONSTRAINT transactions_sync_status_valid
        CHECK (sync_status IN ('localOnly', 'queued', 'processing', 'synced', 'failed'));

ALTER TABLE transactions
    ALTER COLUMN payer_name DROP NOT NULL;

-- The legacy status check predates cancelled/reversed outcomes. Expand it so
-- both the old and new status columns accept the v1 payment lifecycle.
ALTER TABLE transactions
    DROP CONSTRAINT IF EXISTS transactions_status_check,
    ADD CONSTRAINT transactions_status_compat_check
        CHECK (status IN ('pending', 'completed', 'failed', 'cancelled', 'disputed', 'reversed', 'refunded'));

-- Bridge legacy `amount` writes to `amount_minor` and contract writes back to
-- `amount`. A conflicting dual write is rejected instead of silently choosing
-- one value. Both tables use DECIMAL(10,2), which converts exactly to cents.
CREATE OR REPLACE FUNCTION countypay_sync_amount_columns()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    legacy_changed BOOLEAN;
    minor_changed BOOLEAN;
BEGIN
    IF TG_OP = 'INSERT' THEN
        IF NEW.amount IS NULL AND NEW.amount_minor IS NULL THEN
            RAISE EXCEPTION 'amount or amount_minor is required';
        ELSIF NEW.amount IS NULL THEN
            NEW.amount := NEW.amount_minor::NUMERIC / 100;
        ELSIF NEW.amount_minor IS NULL THEN
            NEW.amount_minor := ROUND(NEW.amount * 100)::BIGINT;
        ELSIF NEW.amount_minor <> ROUND(NEW.amount * 100)::BIGINT THEN
            RAISE EXCEPTION 'amount and amount_minor do not match';
        END IF;
    ELSE
        legacy_changed := NEW.amount IS DISTINCT FROM OLD.amount;
        minor_changed := NEW.amount_minor IS DISTINCT FROM OLD.amount_minor;

        IF legacy_changed AND NOT minor_changed THEN
            NEW.amount_minor := ROUND(NEW.amount * 100)::BIGINT;
        ELSIF minor_changed AND NOT legacy_changed THEN
            NEW.amount := NEW.amount_minor::NUMERIC / 100;
        ELSIF legacy_changed AND minor_changed
              AND NEW.amount_minor <> ROUND(NEW.amount * 100)::BIGINT THEN
            RAISE EXCEPTION 'amount and amount_minor do not match';
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER revenue_services_sync_amount_columns
    BEFORE INSERT OR UPDATE OF amount, amount_minor ON revenue_services
    FOR EACH ROW EXECUTE FUNCTION countypay_sync_amount_columns();

CREATE TRIGGER transactions_sync_amount_columns
    BEFORE INSERT OR UPDATE OF amount, amount_minor ON transactions
    FOR EACH ROW EXECUTE FUNCTION countypay_sync_amount_columns();

-- Keep the legacy payment status in sync while old API instances are drained.
CREATE OR REPLACE FUNCTION countypay_sync_payment_status_columns()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    legacy_changed BOOLEAN;
    contract_changed BOOLEAN;
BEGIN
    IF TG_OP = 'INSERT' THEN
        IF NEW.status IS NULL AND NEW.payment_status IS NULL THEN
            NEW.status := 'pending';
            NEW.payment_status := 'pending';
        ELSIF NEW.status IS NULL THEN
            NEW.status := NEW.payment_status;
        ELSIF NEW.payment_status IS NULL THEN
            NEW.payment_status := NEW.status;
        ELSIF NEW.status <> NEW.payment_status THEN
            RAISE EXCEPTION 'status and payment_status do not match';
        END IF;
    ELSE
        legacy_changed := NEW.status IS DISTINCT FROM OLD.status;
        contract_changed := NEW.payment_status IS DISTINCT FROM OLD.payment_status;

        IF legacy_changed AND NOT contract_changed THEN
            NEW.payment_status := NEW.status;
        ELSIF contract_changed AND NOT legacy_changed THEN
            NEW.status := NEW.payment_status;
        ELSIF legacy_changed AND contract_changed
              AND NEW.status IS DISTINCT FROM NEW.payment_status THEN
            RAISE EXCEPTION 'status and payment_status do not match';
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER transactions_sync_payment_status_columns
    BEFORE INSERT OR UPDATE OF status, payment_status ON transactions
    FOR EACH ROW EXECUTE FUNCTION countypay_sync_payment_status_columns();

-- Make the target state explicit for existing server-side transaction rows.
-- Historical recorded_at remains NULL; it is not safely inferable from a
-- timezone-naive timestamp without confirming the original database timezone.
UPDATE transactions
SET sync_status = 'synced'
WHERE sync_status IS NULL;

-- Parent keys used by tenant-consistent composite foreign keys.
ALTER TABLE wards
    ADD CONSTRAINT wards_id_county_unique UNIQUE (id, county_id);
ALTER TABLE users
    ADD CONSTRAINT users_id_county_unique UNIQUE (id, county_id);
ALTER TABLE revenue_services
    ADD CONSTRAINT revenue_services_id_county_unique UNIQUE (id, county_id);
ALTER TABLE transactions
    ADD CONSTRAINT transactions_id_county_unique UNIQUE (id, county_id);

ALTER TABLE users
    ADD CONSTRAINT users_ward_county_fk
    FOREIGN KEY (ward_id, county_id)
    REFERENCES wards (id, county_id)
    NOT VALID;

ALTER TABLE transactions
    ADD CONSTRAINT transactions_officer_county_fk
    FOREIGN KEY (officer_id, county_id)
    REFERENCES users (id, county_id)
    NOT VALID,
    ADD CONSTRAINT transactions_ward_county_fk
    FOREIGN KEY (ward_id, county_id)
    REFERENCES wards (id, county_id)
    NOT VALID,
    ADD CONSTRAINT transactions_service_county_fk
    FOREIGN KEY (service_id, county_id)
    REFERENCES revenue_services (id, county_id)
    NOT VALID;

ALTER TABLE sync_queue
    ADD CONSTRAINT sync_queue_transaction_county_fk
    FOREIGN KEY (transaction_id, county_id)
    REFERENCES transactions (id, county_id)
    NOT VALID;

ALTER TABLE users VALIDATE CONSTRAINT users_ward_county_fk;
ALTER TABLE transactions VALIDATE CONSTRAINT transactions_officer_county_fk;
ALTER TABLE transactions VALIDATE CONSTRAINT transactions_ward_county_fk;
ALTER TABLE transactions VALIDATE CONSTRAINT transactions_service_county_fk;
ALTER TABLE sync_queue VALIDATE CONSTRAINT sync_queue_transaction_county_fk;

