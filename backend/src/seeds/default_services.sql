-- =====================================================
-- Default Revenue Services Seed Data
-- =====================================================
-- This script inserts common revenue services for all 47 counties
-- Each county gets a standard set of revenue collection services
-- =====================================================

-- Common revenue services template (will be inserted for each county)
-- Service types: parking, permit, market, land, building, health, liquor, advertisement, cess, fire

-- NAIROBI COUNTY SERVICES
INSERT INTO revenue_services (county_id, name, amount, service_type, description, is_active) VALUES
(1, 'Parking Fee - CBD', 200.00, 'parking', 'Central Business District parking fee per day', true),
(1, 'Parking Fee - Residential', 100.00, 'parking', 'Residential area parking fee per day', true),
(1, 'Business Permit - Small', 5000.00, 'permit', 'Small business annual permit', true),
(1, 'Business Permit - Medium', 15000.00, 'permit', 'Medium business annual permit', true),
(1, 'Business Permit - Large', 50000.00, 'permit', 'Large business annual permit', true),
(1, 'Market Fee - Daily', 50.00, 'market', 'Daily market stall fee', true),
(1, 'Market Fee - Monthly', 1000.00, 'market', 'Monthly market stall fee', true),
(1, 'Land Rates - Residential', 10000.00, 'land', 'Annual residential land rates', true),
(1, 'Land Rates - Commercial', 50000.00, 'land', 'Annual commercial land rates', true),
(1, 'Building Permit - Residential', 20000.00, 'building', 'Residential building permit', true),
(1, 'Building Permit - Commercial', 100000.00, 'building', 'Commercial building permit', true),
(1, 'Health Certificate', 500.00, 'health', 'Food handler health certificate', true),
(1, 'Liquor License - Bar', 30000.00, 'liquor', 'Annual bar liquor license', true),
(1, 'Liquor License - Restaurant', 20000.00, 'liquor', 'Annual restaurant liquor license', true),
(1, 'Advertisement Fee - Billboard', 50000.00, 'advertisement', 'Annual billboard advertisement fee', true),
(1, 'Cess Fee - Produce', 100.00, 'cess', 'Agricultural produce cess per ton', true),
(1, 'Fire Inspection Certificate', 5000.00, 'fire', 'Annual fire safety inspection', true),
(1, 'Hawker License', 3000.00, 'permit', 'Annual hawker license', true),
(1, 'Matatu Parking', 300.00, 'parking', 'Matatu daily parking fee', true),
(1, 'Garbage Collection - Residential', 500.00, 'service', 'Monthly garbage collection fee', true);

-- MOMBASA COUNTY SERVICES
INSERT INTO revenue_services (county_id, name, amount, service_type, description, is_active) VALUES
(2, 'Parking Fee - CBD', 150.00, 'parking', 'Central Business District parking fee per day', true),
(2, 'Parking Fee - Beach Area', 200.00, 'parking', 'Beach area parking fee per day', true),
(2, 'Business Permit - Small', 4000.00, 'permit', 'Small business annual permit', true),
(2, 'Business Permit - Medium', 12000.00, 'permit', 'Medium business annual permit', true),
(2, 'Business Permit - Large', 40000.00, 'permit', 'Large business annual permit', true),
(2, 'Market Fee - Daily', 50.00, 'market', 'Daily market stall fee', true),
(2, 'Land Rates - Residential', 8000.00, 'land', 'Annual residential land rates', true),
(2, 'Land Rates - Commercial', 40000.00, 'land', 'Annual commercial land rates', true),
(2, 'Building Permit - Residential', 15000.00, 'building', 'Residential building permit', true),
(2, 'Health Certificate', 500.00, 'health', 'Food handler health certificate', true),
(2, 'Liquor License - Bar', 25000.00, 'liquor', 'Annual bar liquor license', true),
(2, 'Beach Access Fee', 100.00, 'service', 'Beach access fee per person', true),
(2, 'Port Cess', 200.00, 'cess', 'Port handling cess per ton', true),
(2, 'Fire Inspection Certificate', 4000.00, 'fire', 'Annual fire safety inspection', true);

-- KISUMU COUNTY SERVICES
INSERT INTO revenue_services (county_id, name, amount, service_type, description, is_active) VALUES
(43, 'Parking Fee - CBD', 100.00, 'parking', 'Central Business District parking fee per day', true),
(43, 'Business Permit - Small', 3000.00, 'permit', 'Small business annual permit', true),
(43, 'Business Permit - Medium', 10000.00, 'permit', 'Medium business annual permit', true),
(43, 'Business Permit - Large', 30000.00, 'permit', 'Large business annual permit', true),
(43, 'Market Fee - Daily', 30.00, 'market', 'Daily market stall fee', true),
(43, 'Market Fee - Monthly', 800.00, 'market', 'Monthly market stall fee', true),
(43, 'Land Rates - Residential', 5000.00, 'land', 'Annual residential land rates', true),
(43, 'Land Rates - Commercial', 25000.00, 'land', 'Annual commercial land rates', true),
(43, 'Building Permit - Residential', 10000.00, 'building', 'Residential building permit', true),
(43, 'Health Certificate', 500.00, 'health', 'Food handler health certificate', true),
(43, 'Liquor License - Bar', 20000.00, 'liquor', 'Annual bar liquor license', true),
(43, 'Fish Cess', 50.00, 'cess', 'Fish cess per kg', true),
(43, 'Fire Inspection Certificate', 3000.00, 'fire', 'Annual fire safety inspection', true);

-- GENERIC SERVICES FOR REMAINING COUNTIES (3-42, 44-47)
-- This creates a standard set of services for all other counties

-- Function to insert standard services for a county
DO $$
DECLARE
    county_record RECORD;
BEGIN
    FOR county_record IN 
        SELECT id, name FROM counties 
        WHERE id NOT IN (1, 2, 43) -- Exclude counties already seeded
    LOOP
        INSERT INTO revenue_services (county_id, name, amount, service_type, description, is_active) VALUES
        (county_record.id, 'Parking Fee - Town Center', 100.00, 'parking', 'Town center parking fee per day', true),
        (county_record.id, 'Business Permit - Small', 3000.00, 'permit', 'Small business annual permit', true),
        (county_record.id, 'Business Permit - Medium', 10000.00, 'permit', 'Medium business annual permit', true),
        (county_record.id, 'Business Permit - Large', 30000.00, 'permit', 'Large business annual permit', true),
        (county_record.id, 'Market Fee - Daily', 30.00, 'market', 'Daily market stall fee', true),
        (county_record.id, 'Market Fee - Monthly', 800.00, 'market', 'Monthly market stall fee', true),
        (county_record.id, 'Land Rates - Residential', 5000.00, 'land', 'Annual residential land rates', true),
        (county_record.id, 'Land Rates - Commercial', 20000.00, 'land', 'Annual commercial land rates', true),
        (county_record.id, 'Building Permit - Residential', 10000.00, 'building', 'Residential building permit', true),
        (county_record.id, 'Building Permit - Commercial', 50000.00, 'building', 'Commercial building permit', true),
        (county_record.id, 'Health Certificate', 500.00, 'health', 'Food handler health certificate', true),
        (county_record.id, 'Liquor License - Bar', 20000.00, 'liquor', 'Annual bar liquor license', true),
        (county_record.id, 'Liquor License - Restaurant', 15000.00, 'liquor', 'Annual restaurant liquor license', true),
        (county_record.id, 'Advertisement Fee - Billboard', 30000.00, 'advertisement', 'Annual billboard advertisement fee', true),
        (county_record.id, 'Cess Fee - Produce', 50.00, 'cess', 'Agricultural produce cess per ton', true),
        (county_record.id, 'Fire Inspection Certificate', 3000.00, 'fire', 'Annual fire safety inspection', true),
        (county_record.id, 'Hawker License', 2000.00, 'permit', 'Annual hawker license', true),
        (county_record.id, 'Garbage Collection - Residential', 300.00, 'service', 'Monthly garbage collection fee', true),
        (county_record.id, 'Water Connection Fee', 5000.00, 'service', 'New water connection fee', true),
        (county_record.id, 'Sewerage Connection Fee', 5000.00, 'service', 'New sewerage connection fee', true);
    END LOOP;
END $$;

-- =====================================================
-- Verification Queries
-- =====================================================
-- SELECT COUNT(*) as total_services FROM revenue_services;
-- SELECT c.name, COUNT(rs.id) as service_count 
-- FROM counties c 
-- LEFT JOIN revenue_services rs ON c.id = rs.county_id 
-- GROUP BY c.name 
-- ORDER BY c.name;
-- SELECT service_type, COUNT(*) as count 
-- FROM revenue_services 
-- GROUP BY service_type 
-- ORDER BY count DESC;

-- Made with Bob
