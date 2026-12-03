-- County Revenue Collection System - Database Schema
-- Multi-tenant design with county_id isolation
-- PostgreSQL 14+

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ============================================================================
-- CORE TABLES
-- ============================================================================

-- Counties Table (47 counties in Kenya)
CREATE TABLE counties (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE,
    code VARCHAR(10) NOT NULL UNIQUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Create index on county code for faster lookups
CREATE INDEX idx_counties_code ON counties(code);

-- ============================================================================
-- Wards Table (Sub-county administrative units)
CREATE TABLE wards (
    id SERIAL PRIMARY KEY,
    county_id INTEGER NOT NULL REFERENCES counties(id) ON DELETE CASCADE,
    name VARCHAR(100) NOT NULL,
    code VARCHAR(20) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(county_id, code)
);

-- Indexes for county isolation and lookups
CREATE INDEX idx_wards_county_id ON wards(county_id);
CREATE INDEX idx_wards_code ON wards(code);

-- ============================================================================
-- Users Table (Revenue officers, supervisors, CFOs)
CREATE TABLE users (
    id SERIAL PRIMARY KEY,
    county_id INTEGER NOT NULL REFERENCES counties(id) ON DELETE CASCADE,
    ward_id INTEGER REFERENCES wards(id) ON DELETE SET NULL,
    email VARCHAR(255) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    full_name VARCHAR(255) NOT NULL,
    phone_number VARCHAR(20),
    role VARCHAR(50) NOT NULL CHECK (role IN ('officer', 'supervisor', 'cfo', 'admin')),
    is_active BOOLEAN DEFAULT true,
    last_login TIMESTAMP,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Indexes for authentication and county isolation
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_county_id ON users(county_id);
CREATE INDEX idx_users_ward_id ON users(ward_id);
CREATE INDEX idx_users_role ON users(role);

-- ============================================================================
-- Revenue Services Table (Types of services that generate revenue)
CREATE TABLE revenue_services (
    id SERIAL PRIMARY KEY,
    county_id INTEGER NOT NULL REFERENCES counties(id) ON DELETE CASCADE,
    name VARCHAR(255) NOT NULL,
    description TEXT,
    amount DECIMAL(10, 2) NOT NULL,
    service_type VARCHAR(100) NOT NULL,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(county_id, name)
);

-- Indexes for county isolation and service lookups
CREATE INDEX idx_revenue_services_county_id ON revenue_services(county_id);
CREATE INDEX idx_revenue_services_type ON revenue_services(service_type);
CREATE INDEX idx_revenue_services_active ON revenue_services(is_active);

-- ============================================================================
-- Transactions Table (Core revenue collection records)
CREATE TABLE transactions (
    id SERIAL PRIMARY KEY,
    county_id INTEGER NOT NULL REFERENCES counties(id) ON DELETE CASCADE,
    transaction_ref VARCHAR(100) NOT NULL UNIQUE,
    officer_id INTEGER NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    ward_id INTEGER NOT NULL REFERENCES wards(id) ON DELETE RESTRICT,
    service_id INTEGER NOT NULL REFERENCES revenue_services(id) ON DELETE RESTRICT,
    payer_name VARCHAR(255) NOT NULL,
    payer_phone VARCHAR(20),
    payer_id_number VARCHAR(50),
    amount DECIMAL(10, 2) NOT NULL,
    payment_method VARCHAR(50) NOT NULL CHECK (payment_method IN ('mpesa', 'cash', 'card', 'bank_transfer')),
    mpesa_receipt_number VARCHAR(100),
    status VARCHAR(50) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'completed', 'failed', 'disputed', 'refunded')),
    notes TEXT,
    synced_at TIMESTAMP,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Indexes for county isolation, queries, and reporting
CREATE INDEX idx_transactions_county_id ON transactions(county_id);
CREATE INDEX idx_transactions_officer_id ON transactions(officer_id);
CREATE INDEX idx_transactions_ward_id ON transactions(ward_id);
CREATE INDEX idx_transactions_service_id ON transactions(service_id);
CREATE INDEX idx_transactions_status ON transactions(status);
CREATE INDEX idx_transactions_payment_method ON transactions(payment_method);
CREATE INDEX idx_transactions_created_at ON transactions(created_at);
CREATE INDEX idx_transactions_ref ON transactions(transaction_ref);

-- Composite index for common queries (county + date range)
CREATE INDEX idx_transactions_county_date ON transactions(county_id, created_at DESC);

-- ============================================================================
-- Sync Queue Table (Offline transaction sync management)
CREATE TABLE sync_queue (
    id SERIAL PRIMARY KEY,
    county_id INTEGER NOT NULL REFERENCES counties(id) ON DELETE CASCADE,
    transaction_id INTEGER REFERENCES transactions(id) ON DELETE CASCADE,
    payload JSONB NOT NULL,
    retry_count INTEGER DEFAULT 0,
    status VARCHAR(50) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'processing', 'completed', 'failed')),
    error_message TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    processed_at TIMESTAMP
);

-- Indexes for sync queue processing
CREATE INDEX idx_sync_queue_county_id ON sync_queue(county_id);
CREATE INDEX idx_sync_queue_status ON sync_queue(status);
CREATE INDEX idx_sync_queue_transaction_id ON sync_queue(transaction_id);
CREATE INDEX idx_sync_queue_created_at ON sync_queue(created_at);

-- ============================================================================
-- Refresh Tokens Table (JWT refresh token management)
CREATE TABLE refresh_tokens (
    id SERIAL PRIMARY KEY,
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    token VARCHAR(500) NOT NULL UNIQUE,
    expires_at TIMESTAMP NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    revoked_at TIMESTAMP
);

-- Indexes for token validation
CREATE INDEX idx_refresh_tokens_user_id ON refresh_tokens(user_id);
CREATE INDEX idx_refresh_tokens_token ON refresh_tokens(token);
CREATE INDEX idx_refresh_tokens_expires_at ON refresh_tokens(expires_at);

-- ============================================================================
-- Audit Log Table (Track all important actions)
CREATE TABLE audit_logs (
    id SERIAL PRIMARY KEY,
    county_id INTEGER NOT NULL REFERENCES counties(id) ON DELETE CASCADE,
    user_id INTEGER REFERENCES users(id) ON DELETE SET NULL,
    action VARCHAR(100) NOT NULL,
    entity_type VARCHAR(100) NOT NULL,
    entity_id INTEGER,
    old_values JSONB,
    new_values JSONB,
    ip_address VARCHAR(45),
    user_agent TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Indexes for audit log queries
CREATE INDEX idx_audit_logs_county_id ON audit_logs(county_id);
CREATE INDEX idx_audit_logs_user_id ON audit_logs(user_id);
CREATE INDEX idx_audit_logs_action ON audit_logs(action);
CREATE INDEX idx_audit_logs_entity ON audit_logs(entity_type, entity_id);
CREATE INDEX idx_audit_logs_created_at ON audit_logs(created_at DESC);

-- ============================================================================
-- FUNCTIONS AND TRIGGERS
-- ============================================================================

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Apply updated_at trigger to all relevant tables
CREATE TRIGGER update_counties_updated_at BEFORE UPDATE ON counties
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_wards_updated_at BEFORE UPDATE ON wards
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_revenue_services_updated_at BEFORE UPDATE ON revenue_services
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_transactions_updated_at BEFORE UPDATE ON transactions
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_sync_queue_updated_at BEFORE UPDATE ON sync_queue
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================================================
-- VIEWS FOR REPORTING
-- ============================================================================

-- Daily revenue summary by county
CREATE VIEW daily_revenue_summary AS
SELECT 
    county_id,
    DATE(created_at) as transaction_date,
    COUNT(*) as transaction_count,
    SUM(amount) as total_amount,
    COUNT(DISTINCT officer_id) as active_officers,
    COUNT(DISTINCT ward_id) as active_wards
FROM transactions
WHERE status = 'completed'
GROUP BY county_id, DATE(created_at);

-- Ward performance view
CREATE VIEW ward_performance AS
SELECT 
    w.id as ward_id,
    w.name as ward_name,
    w.county_id,
    COUNT(t.id) as transaction_count,
    SUM(t.amount) as total_revenue,
    COUNT(DISTINCT t.officer_id) as officer_count,
    MAX(t.created_at) as last_transaction_date
FROM wards w
LEFT JOIN transactions t ON w.id = t.ward_id AND t.status = 'completed'
GROUP BY w.id, w.name, w.county_id;

-- Officer performance view
CREATE VIEW officer_performance AS
SELECT 
    u.id as officer_id,
    u.full_name,
    u.county_id,
    u.ward_id,
    COUNT(t.id) as transaction_count,
    SUM(t.amount) as total_collected,
    AVG(t.amount) as average_transaction,
    MAX(t.created_at) as last_transaction_date
FROM users u
LEFT JOIN transactions t ON u.id = t.officer_id AND t.status = 'completed'
WHERE u.role = 'officer'
GROUP BY u.id, u.full_name, u.county_id, u.ward_id;

-- ============================================================================
-- COMMENTS FOR DOCUMENTATION
-- ============================================================================

COMMENT ON TABLE counties IS 'Master table for Kenya''s 47 counties';
COMMENT ON TABLE wards IS 'Sub-county administrative units within each county';
COMMENT ON TABLE users IS 'System users: officers, supervisors, CFOs, and admins';
COMMENT ON TABLE revenue_services IS 'Types of services that generate revenue for counties';
COMMENT ON TABLE transactions IS 'Core revenue collection records with county isolation';
COMMENT ON TABLE sync_queue IS 'Queue for syncing offline transactions to the server';
COMMENT ON TABLE refresh_tokens IS 'JWT refresh tokens for authentication';
COMMENT ON TABLE audit_logs IS 'Audit trail for all important system actions';

COMMENT ON COLUMN users.role IS 'User role: officer (collects revenue), supervisor (ward oversight), cfo (county-wide analytics), admin (system admin)';
COMMENT ON COLUMN transactions.status IS 'Transaction status: pending, completed, failed, disputed, refunded';
COMMENT ON COLUMN transactions.payment_method IS 'Payment method: mpesa, cash, card, bank_transfer';
COMMENT ON COLUMN sync_queue.status IS 'Sync status: pending, processing, completed, failed';

-- ============================================================================
-- INITIAL DATA (Optional - can be moved to seed files)
-- ============================================================================

-- No default users are inserted. Bootstrap the first administrator with the
-- controlled backend/scripts/create-admin.js command after migrations/seeding.

-- ============================================================================
-- END OF SCHEMA
-- ============================================================================

-- Made with Bob
