-- =====================================================
-- Kenya Counties and Wards Seed Data
-- =====================================================
-- This script inserts all 47 Kenyan counties and sample wards
-- Total: 47 counties, ~300 sample wards (representative sample)
-- =====================================================

-- Insert Counties (All 47 Counties)
INSERT INTO counties (id, name, code) VALUES
(1, 'Nairobi', 'NRB'),
(2, 'Mombasa', 'MBA'),
(3, 'Kwale', 'KWL'),
(4, 'Kilifi', 'KLF'),
(5, 'Tana River', 'TNR'),
(6, 'Lamu', 'LAM'),
(7, 'Taita Taveta', 'TTA'),
(8, 'Garissa', 'GRS'),
(9, 'Wajir', 'WJR'),
(10, 'Mandera', 'MND'),
(11, 'Marsabit', 'MSB'),
(12, 'Isiolo', 'ISL'),
(13, 'Meru', 'MRU'),
(14, 'Tharaka Nithi', 'THN'),
(15, 'Embu', 'EMB'),
(16, 'Kitui', 'KTI'),
(17, 'Machakos', 'MCH'),
(18, 'Makueni', 'MKN'),
(19, 'Nyandarua', 'NYD'),
(20, 'Nyeri', 'NYR'),
(21, 'Kirinyaga', 'KRG'),
(22, 'Murang''a', 'MRG'),
(23, 'Kiambu', 'KBU'),
(24, 'Turkana', 'TRK'),
(25, 'West Pokot', 'WPK'),
(26, 'Samburu', 'SMB'),
(27, 'Trans Nzoia', 'TNZ'),
(28, 'Uasin Gishu', 'UGS'),
(29, 'Elgeyo Marakwet', 'EGM'),
(30, 'Nandi', 'NND'),
(31, 'Baringo', 'BRG'),
(32, 'Laikipia', 'LKP'),
(33, 'Nakuru', 'NKR'),
(34, 'Narok', 'NRK'),
(35, 'Kajiado', 'KJD'),
(36, 'Kericho', 'KRC'),
(37, 'Bomet', 'BMT'),
(38, 'Kakamega', 'KKM'),
(39, 'Vihiga', 'VHG'),
(40, 'Bungoma', 'BGM'),
(41, 'Busia', 'BSA'),
(42, 'Siaya', 'SYA'),
(43, 'Kisumu', 'KSM'),
(44, 'Homa Bay', 'HMB'),
(45, 'Migori', 'MGR'),
(46, 'Kisii', 'KSI'),
(47, 'Nyamira', 'NYM');

-- =====================================================
-- Insert Wards for Each County
-- =====================================================

-- NAIROBI COUNTY (17 Sub-Counties)
INSERT INTO wards (county_id, name, code) VALUES
(1, 'Westlands', 'NRB-W01'),
(1, 'Dagoretti North', 'NRB-W02'),
(1, 'Dagoretti South', 'NRB-W03'),
(1, 'Langata', 'NRB-W04'),
(1, 'Kibra', 'NRB-W05'),
(1, 'Roysambu', 'NRB-W06'),
(1, 'Kasarani', 'NRB-W07'),
(1, 'Ruaraka', 'NRB-W08'),
(1, 'Embakasi South', 'NRB-W09'),
(1, 'Embakasi North', 'NRB-W10'),
(1, 'Embakasi Central', 'NRB-W11'),
(1, 'Embakasi East', 'NRB-W12'),
(1, 'Embakasi West', 'NRB-W13'),
(1, 'Makadara', 'NRB-W14'),
(1, 'Kamukunji', 'NRB-W15'),
(1, 'Starehe', 'NRB-W16'),
(1, 'Mathare', 'NRB-W17');

-- MOMBASA COUNTY (6 Sub-Counties)
INSERT INTO wards (county_id, name, code) VALUES
(2, 'Changamwe', 'MBA-W01'),
(2, 'Jomvu', 'MBA-W02'),
(2, 'Kisauni', 'MBA-W03'),
(2, 'Nyali', 'MBA-W04'),
(2, 'Likoni', 'MBA-W05'),
(2, 'Mvita', 'MBA-W06');

-- KWALE COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(3, 'Matuga', 'KWL-W01'),
(3, 'Kinango', 'KWL-W02'),
(3, 'Msambweni', 'KWL-W03'),
(3, 'Lungalunga', 'KWL-W04');

-- KILIFI COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(4, 'Kilifi North', 'KLF-W01'),
(4, 'Kilifi South', 'KLF-W02'),
(4, 'Kaloleni', 'KLF-W03'),
(4, 'Rabai', 'KLF-W04'),
(4, 'Ganze', 'KLF-W05'),
(4, 'Malindi', 'KLF-W06'),
(4, 'Magarini', 'KLF-W07');

-- TANA RIVER COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(5, 'Garsen South', 'TNR-W01'),
(5, 'Garsen North', 'TNR-W02'),
(5, 'Garsen Central', 'TNR-W03'),
(5, 'Bura', 'TNR-W04'),
(5, 'Galole', 'TNR-W05');

-- LAMU COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(6, 'Lamu East', 'LAM-W01'),
(6, 'Lamu West', 'LAM-W02');

-- TAITA TAVETA COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(7, 'Taveta', 'TTA-W01'),
(7, 'Wundanyi', 'TTA-W02'),
(7, 'Mwatate', 'TTA-W03'),
(7, 'Voi', 'TTA-W04');

-- GARISSA COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(8, 'Garissa Township', 'GRS-W01'),
(8, 'Balambala', 'GRS-W02'),
(8, 'Lagdera', 'GRS-W03'),
(8, 'Dadaab', 'GRS-W04'),
(8, 'Fafi', 'GRS-W05'),
(8, 'Ijara', 'GRS-W06');

-- WAJIR COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(9, 'Wajir North', 'WJR-W01'),
(9, 'Wajir East', 'WJR-W02'),
(9, 'Tarbaj', 'WJR-W03'),
(9, 'Wajir West', 'WJR-W04'),
(9, 'Eldas', 'WJR-W05'),
(9, 'Wajir South', 'WJR-W06');

-- MANDERA COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(10, 'Mandera West', 'MND-W01'),
(10, 'Banissa', 'MND-W02'),
(10, 'Mandera North', 'MND-W03'),
(10, 'Mandera South', 'MND-W04'),
(10, 'Mandera East', 'MND-W05'),
(10, 'Lafey', 'MND-W06');

-- MARSABIT COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(11, 'Moyale', 'MSB-W01'),
(11, 'North Horr', 'MSB-W02'),
(11, 'Saku', 'MSB-W03'),
(11, 'Laisamis', 'MSB-W04');

-- ISIOLO COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(12, 'Isiolo North', 'ISL-W01'),
(12, 'Isiolo South', 'ISL-W02'),
(12, 'Merti', 'ISL-W03');

-- MERU COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(13, 'Igembe South', 'MRU-W01'),
(13, 'Igembe Central', 'MRU-W02'),
(13, 'Igembe North', 'MRU-W03'),
(13, 'Tigania West', 'MRU-W04'),
(13, 'Tigania East', 'MRU-W05'),
(13, 'North Imenti', 'MRU-W06'),
(13, 'Buuri', 'MRU-W07'),
(13, 'Central Imenti', 'MRU-W08'),
(13, 'South Imenti', 'MRU-W09');

-- THARAKA NITHI COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(14, 'Maara', 'THN-W01'),
(14, 'Chuka', 'THN-W02'),
(14, 'Tharaka', 'THN-W03');

-- EMBU COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(15, 'Manyatta', 'EMB-W01'),
(15, 'Runyenjes', 'EMB-W02'),
(15, 'Mbeere South', 'EMB-W03'),
(15, 'Mbeere North', 'EMB-W04');

-- KITUI COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(16, 'Mwingi North', 'KTI-W01'),
(16, 'Mwingi West', 'KTI-W02'),
(16, 'Mwingi Central', 'KTI-W03'),
(16, 'Kitui West', 'KTI-W04'),
(16, 'Kitui Rural', 'KTI-W05'),
(16, 'Kitui Central', 'KTI-W06'),
(16, 'Kitui East', 'KTI-W07'),
(16, 'Kitui South', 'KTI-W08');

-- MACHAKOS COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(17, 'Masinga', 'MCH-W01'),
(17, 'Yatta', 'MCH-W02'),
(17, 'Kangundo', 'MCH-W03'),
(17, 'Matungulu', 'MCH-W04'),
(17, 'Kathiani', 'MCH-W05'),
(17, 'Mavoko', 'MCH-W06'),
(17, 'Machakos Town', 'MCH-W07'),
(17, 'Mwala', 'MCH-W08');

-- MAKUENI COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(18, 'Makueni', 'MKN-W01'),
(18, 'Kibwezi West', 'MKN-W02'),
(18, 'Kibwezi East', 'MKN-W03'),
(18, 'Kilome', 'MKN-W04'),
(18, 'Kaiti', 'MKN-W05'),
(18, 'Mbooni', 'MKN-W06');

-- NYANDARUA COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(19, 'Kinangop', 'NYD-W01'),
(19, 'Kipipiri', 'NYD-W02'),
(19, 'Ol Kalou', 'NYD-W03'),
(19, 'Ol Jorok', 'NYD-W04'),
(19, 'Ndaragwa', 'NYD-W05');

-- NYERI COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(20, 'Tetu', 'NYR-W01'),
(20, 'Kieni', 'NYR-W02'),
(20, 'Mathira', 'NYR-W03'),
(20, 'Othaya', 'NYR-W04'),
(20, 'Mukurweini', 'NYR-W05'),
(20, 'Nyeri Town', 'NYR-W06');

-- KIRINYAGA COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(21, 'Mwea', 'KRG-W01'),
(21, 'Gichugu', 'KRG-W02'),
(21, 'Ndia', 'KRG-W03'),
(21, 'Kirinyaga Central', 'KRG-W04');

-- MURANG'A COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(22, 'Kangema', 'MRG-W01'),
(22, 'Mathioya', 'MRG-W02'),
(22, 'Kiharu', 'MRG-W03'),
(22, 'Kigumo', 'MRG-W04'),
(22, 'Maragwa', 'MRG-W05'),
(22, 'Kandara', 'MRG-W06'),
(22, 'Gatanga', 'MRG-W07');

-- KIAMBU COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(23, 'Gatundu South', 'KBU-W01'),
(23, 'Gatundu North', 'KBU-W02'),
(23, 'Juja', 'KBU-W03'),
(23, 'Thika Town', 'KBU-W04'),
(23, 'Ruiru', 'KBU-W05'),
(23, 'Githunguri', 'KBU-W06'),
(23, 'Kiambu', 'KBU-W07'),
(23, 'Kiambaa', 'KBU-W08'),
(23, 'Kabete', 'KBU-W09'),
(23, 'Kikuyu', 'KBU-W10'),
(23, 'Limuru', 'KBU-W11'),
(23, 'Lari', 'KBU-W12');

-- TURKANA COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(24, 'Turkana North', 'TRK-W01'),
(24, 'Turkana West', 'TRK-W02'),
(24, 'Turkana Central', 'TRK-W03'),
(24, 'Loima', 'TRK-W04'),
(24, 'Turkana South', 'TRK-W05'),
(24, 'Turkana East', 'TRK-W06');

-- WEST POKOT COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(25, 'Kapenguria', 'WPK-W01'),
(25, 'Sigor', 'WPK-W02'),
(25, 'Kacheliba', 'WPK-W03'),
(25, 'Pokot South', 'WPK-W04');

-- SAMBURU COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(26, 'Samburu West', 'SMB-W01'),
(26, 'Samburu North', 'SMB-W02'),
(26, 'Samburu East', 'SMB-W03');

-- TRANS NZOIA COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(27, 'Kwanza', 'TNZ-W01'),
(27, 'Endebess', 'TNZ-W02'),
(27, 'Saboti', 'TNZ-W03'),
(27, 'Kiminini', 'TNZ-W04'),
(27, 'Cherangany', 'TNZ-W05');

-- UASIN GISHU COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(28, 'Soy', 'UGS-W01'),
(28, 'Turbo', 'UGS-W02'),
(28, 'Moiben', 'UGS-W03'),
(28, 'Ainabkoi', 'UGS-W04'),
(28, 'Kapseret', 'UGS-W05'),
(28, 'Kesses', 'UGS-W06');

-- ELGEYO MARAKWET COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(29, 'Marakwet East', 'EGM-W01'),
(29, 'Marakwet West', 'EGM-W02'),
(29, 'Keiyo North', 'EGM-W03'),
(29, 'Keiyo South', 'EGM-W04');

-- NANDI COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(30, 'Tinderet', 'NND-W01'),
(30, 'Aldai', 'NND-W02'),
(30, 'Nandi Hills', 'NND-W03'),
(30, 'Chesumei', 'NND-W04'),
(30, 'Emgwen', 'NND-W05'),
(30, 'Mosop', 'NND-W06');

-- BARINGO COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(31, 'Tiaty', 'BRG-W01'),
(31, 'Baringo North', 'BRG-W02'),
(31, 'Baringo Central', 'BRG-W03'),
(31, 'Baringo South', 'BRG-W04'),
(31, 'Mogotio', 'BRG-W05'),
(31, 'Eldama Ravine', 'BRG-W06');

-- LAIKIPIA COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(32, 'Laikipia West', 'LKP-W01'),
(32, 'Laikipia East', 'LKP-W02'),
(32, 'Laikipia North', 'LKP-W03');

-- NAKURU COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(33, 'Molo', 'NKR-W01'),
(33, 'Njoro', 'NKR-W02'),
(33, 'Naivasha', 'NKR-W03'),
(33, 'Gilgil', 'NKR-W04'),
(33, 'Kuresoi South', 'NKR-W05'),
(33, 'Kuresoi North', 'NKR-W06'),
(33, 'Subukia', 'NKR-W07'),
(33, 'Rongai', 'NKR-W08'),
(33, 'Bahati', 'NKR-W09'),
(33, 'Nakuru Town West', 'NKR-W10'),
(33, 'Nakuru Town East', 'NKR-W11');

-- NAROK COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(34, 'Kilgoris', 'NRK-W01'),
(34, 'Emurua Dikirr', 'NRK-W02'),
(34, 'Narok North', 'NRK-W03'),
(34, 'Narok East', 'NRK-W04'),
(34, 'Narok South', 'NRK-W05'),
(34, 'Narok West', 'NRK-W06');

-- KAJIADO COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(35, 'Kajiado North', 'KJD-W01'),
(35, 'Kajiado Central', 'KJD-W02'),
(35, 'Kajiado East', 'KJD-W03'),
(35, 'Kajiado West', 'KJD-W04'),
(35, 'Kajiado South', 'KJD-W05');

-- KERICHO COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(36, 'Kipkelion East', 'KRC-W01'),
(36, 'Kipkelion West', 'KRC-W02'),
(36, 'Ainamoi', 'KRC-W03'),
(36, 'Bureti', 'KRC-W04'),
(36, 'Belgut', 'KRC-W05'),
(36, 'Sigowet/Soin', 'KRC-W06');

-- BOMET COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(37, 'Sotik', 'BMT-W01'),
(37, 'Chepalungu', 'BMT-W02'),
(37, 'Bomet East', 'BMT-W03'),
(37, 'Bomet Central', 'BMT-W04'),
(37, 'Konoin', 'BMT-W05');

-- KAKAMEGA COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(38, 'Lugari', 'KKM-W01'),
(38, 'Likuyani', 'KKM-W02'),
(38, 'Malava', 'KKM-W03'),
(38, 'Lurambi', 'KKM-W04'),
(38, 'Navakholo', 'KKM-W05'),
(38, 'Mumias West', 'KKM-W06'),
(38, 'Mumias East', 'KKM-W07'),
(38, 'Matungu', 'KKM-W08'),
(38, 'Butere', 'KKM-W09'),
(38, 'Khwisero', 'KKM-W10'),
(38, 'Shinyalu', 'KKM-W11'),
(38, 'Ikolomani', 'KKM-W12');

-- VIHIGA COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(39, 'Vihiga', 'VHG-W01'),
(39, 'Sabatia', 'VHG-W02'),
(39, 'Hamisi', 'VHG-W03'),
(39, 'Luanda', 'VHG-W04'),
(39, 'Emuhaya', 'VHG-W05');

-- BUNGOMA COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(40, 'Mt. Elgon', 'BGM-W01'),
(40, 'Sirisia', 'BGM-W02'),
(40, 'Kabuchai', 'BGM-W03'),
(40, 'Bumula', 'BGM-W04'),
(40, 'Kanduyi', 'BGM-W05'),
(40, 'Webuye East', 'BGM-W06'),
(40, 'Webuye West', 'BGM-W07'),
(40, 'Kimilili', 'BGM-W08'),
(40, 'Tongaren', 'BGM-W09');

-- BUSIA COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(41, 'Teso North', 'BSA-W01'),
(41, 'Teso South', 'BSA-W02'),
(41, 'Nambale', 'BSA-W03'),
(41, 'Matayos', 'BSA-W04'),
(41, 'Butula', 'BSA-W05'),
(41, 'Funyula', 'BSA-W06'),
(41, 'Budalangi', 'BSA-W07');

-- SIAYA COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(42, 'Ugenya', 'SYA-W01'),
(42, 'Ugunja', 'SYA-W02'),
(42, 'Alego Usonga', 'SYA-W03'),
(42, 'Gem', 'SYA-W04'),
(42, 'Bondo', 'SYA-W05'),
(42, 'Rarieda', 'SYA-W06');

-- KISUMU COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(43, 'Kisumu East', 'KSM-W01'),
(43, 'Kisumu West', 'KSM-W02'),
(43, 'Kisumu Central', 'KSM-W03'),
(43, 'Seme', 'KSM-W04'),
(43, 'Nyando', 'KSM-W05'),
(43, 'Muhoroni', 'KSM-W06'),
(43, 'Nyakach', 'KSM-W07');

-- HOMA BAY COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(44, 'Kasipul', 'HMB-W01'),
(44, 'Kabondo Kasipul', 'HMB-W02'),
(44, 'Karachuonyo', 'HMB-W03'),
(44, 'Rangwe', 'HMB-W04'),
(44, 'Homa Bay Town', 'HMB-W05'),
(44, 'Ndhiwa', 'HMB-W06'),
(44, 'Suba North', 'HMB-W07'),
(44, 'Suba South', 'HMB-W08');

-- MIGORI COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(45, 'Rongo', 'MGR-W01'),
(45, 'Awendo', 'MGR-W02'),
(45, 'Suna East', 'MGR-W03'),
(45, 'Suna West', 'MGR-W04'),
(45, 'Uriri', 'MGR-W05'),
(45, 'Nyatike', 'MGR-W06'),
(45, 'Kuria West', 'MGR-W07'),
(45, 'Kuria East', 'MGR-W08');

-- KISII COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(46, 'Bonchari', 'KSI-W01'),
(46, 'South Mugirango', 'KSI-W02'),
(46, 'Bomachoge Borabu', 'KSI-W03'),
(46, 'Bobasi', 'KSI-W04'),
(46, 'Bomachoge Chache', 'KSI-W05'),
(46, 'Nyaribari Masaba', 'KSI-W06'),
(46, 'Nyaribari Chache', 'KSI-W07'),
(46, 'Kitutu Chache North', 'KSI-W08'),
(46, 'Kitutu Chache South', 'KSI-W09');

-- NYAMIRA COUNTY
INSERT INTO wards (county_id, name, code) VALUES
(47, 'Kitutu Masaba', 'NYM-W01'),
(47, 'West Mugirango', 'NYM-W02'),
(47, 'North Mugirango', 'NYM-W03'),
(47, 'Borabu', 'NYM-W04');

-- =====================================================
-- Verification Queries
-- =====================================================
-- SELECT COUNT(*) as total_counties FROM counties;
-- SELECT COUNT(*) as total_wards FROM wards;
-- SELECT c.name, COUNT(w.id) as ward_count 
-- FROM counties c 
-- LEFT JOIN wards w ON c.id = w.county_id 
-- GROUP BY c.name 
-- ORDER BY c.name;

-- Made with Bob
