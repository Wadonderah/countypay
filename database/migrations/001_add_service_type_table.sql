-- Migration: Add service_types table for better categorization
-- Date: 2026-06-10
-- Description: Create a separate table for service types to normalize revenue_services

-- Create service_types table
CREATE TABLE IF NOT EXISTS service_types (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE,
    description TEXT,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Add trigger for updated_at
CREATE TRIGGER update_service_types_updated_at BEFORE UPDATE ON service_types
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Insert common service types
INSERT INTO service_types (name, description) VALUES
    ('Business Permit', 'Licenses for business operations'),
    ('Parking Fee', 'Vehicle parking charges'),
    ('Market Fee', 'Market stall and vendor fees'),
    ('Land Rates', 'Property and land taxation'),
    ('Building Permit', 'Construction and building approvals'),
    ('Health Certificate', 'Health inspection and certification'),
    ('Liquor License', 'Alcohol sales and distribution permits'),
    ('Advertisement Fee', 'Billboard and signage permits'),
    ('Cess', 'Agricultural produce cess'),
    ('Fire Certificate', 'Fire safety inspection and certification'),
    ('Single Business Permit', 'Unified business operating license'),
    ('Food Handlers Certificate', 'Food safety certification'),
    ('Slaughter Fee', 'Abattoir and slaughter services'),
    ('Conservancy Fee', 'Waste management and sanitation'),
    ('Other', 'Miscellaneous revenue services');

-- Add foreign key to revenue_services (if not exists)
-- Note: This assumes service_type column in revenue_services is currently VARCHAR
-- We'll add a new column service_type_id and migrate data

ALTER TABLE revenue_services ADD COLUMN IF NOT EXISTS service_type_id INTEGER REFERENCES service_types(id);

-- Create index on the new foreign key
CREATE INDEX IF NOT EXISTS idx_revenue_services_service_type_id ON revenue_services(service_type_id);

-- Migration note: After running this migration, you should:
-- 1. Map existing service_type VARCHAR values to service_type_id
-- 2. Update all revenue_services records with appropriate service_type_id
-- 3. Consider making service_type_id NOT NULL after data migration
-- 4. Optionally drop the old service_type VARCHAR column

COMMENT ON TABLE service_types IS 'Normalized table for revenue service categories';
COMMENT ON COLUMN revenue_services.service_type_id IS 'Foreign key to service_types table (replaces service_type VARCHAR)';

-- Made with Bob
