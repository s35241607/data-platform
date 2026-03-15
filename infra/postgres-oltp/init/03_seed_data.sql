-- ============================================================
-- PostgreSQL OLTP: Seed Data v2 (ERP + Procurement)
-- ============================================================

-- ─── Product Categories ──────────────────────────────────────
INSERT INTO erp.product_categories (category_code, category_name, parent_id) VALUES
    ('ELEC',   'Electronics',         NULL),
    ('MECH',   'Mechanical Parts',    NULL),
    ('CHEM',   'Chemical & Material', NULL),
    ('SVC',    'Services',            NULL);

INSERT INTO erp.product_categories (category_code, category_name, parent_id) VALUES
    ('ELEC-IC',  'Integrated Circuits',  (SELECT category_id FROM erp.product_categories WHERE category_code = 'ELEC')),
    ('ELEC-PCB', 'PCB & Boards',         (SELECT category_id FROM erp.product_categories WHERE category_code = 'ELEC')),
    ('ELEC-PSU', 'Power Supply Units',   (SELECT category_id FROM erp.product_categories WHERE category_code = 'ELEC')),
    ('MECH-FAS', 'Fasteners',            (SELECT category_id FROM erp.product_categories WHERE category_code = 'MECH')),
    ('MECH-ENC', 'Enclosures & Cases',   (SELECT category_id FROM erp.product_categories WHERE category_code = 'MECH')),
    ('CHEM-SOL', 'Solder & Flux',        (SELECT category_id FROM erp.product_categories WHERE category_code = 'CHEM')),
    ('SVC-MNT',  'Maintenance Service',  (SELECT category_id FROM erp.product_categories WHERE category_code = 'SVC')),
    ('SVC-ENG',  'Engineering Service',  (SELECT category_id FROM erp.product_categories WHERE category_code = 'SVC'));

-- ─── Warehouses ───────────────────────────────────────────────
INSERT INTO erp.warehouses (warehouse_code, warehouse_name, location) VALUES
    ('WH-TPE', 'Taipei Main Warehouse',    'Taipei, Taiwan'),
    ('WH-TYN', 'Taoyuan Distribution Hub', 'Taoyuan, Taiwan'),
    ('WH-TXG', 'Taichung Warehouse',       'Taichung, Taiwan');

-- ─── Suppliers ───────────────────────────────────────────────
INSERT INTO erp.suppliers
    (supplier_code, supplier_name, contact_name, contact_email, contact_phone,
     country, city, payment_term_days, supplier_tier, lead_time_days) VALUES
    ('SUP-0001', 'STMicroelectronics Taiwan',  'James Lee',   'james.lee@st.com',        '+886-2-2700-1000', 'Taiwan', 'Taipei',     60, 'A', 21),
    ('SUP-0002', 'Espressif Systems',          'Lynn Chen',   'lynn.chen@espressif.com', '+886-2-2758-2100', 'Taiwan', 'Taipei',     45, 'A', 14),
    ('SUP-0003', 'PCB Express Ltd.',           'Mike Wang',   'mike.w@pcbexpress.tw',    '+886-4-2350-8000', 'Taiwan', 'Taichung',   30, 'B', 10),
    ('SUP-0004', 'FastTech Hardware Co.',      'Nancy Hsu',   'nancy@fasttech-hw.tw',    '+886-3-270-5500',  'Taiwan', 'Taoyuan',    30, 'B',  7),
    ('SUP-0005', 'ChemSol Materials Inc.',     'Oscar Tsai',  'oscar.tsai@chemsol.tw',   '+886-7-330-2200',  'Taiwan', 'Kaohsiung',  30, 'C', 14),
    ('SUP-0006', 'GlobalPower Components',     'Priya Sharma','p.sharma@globalpower.com','+886-2-2881-3300', 'Taiwan', 'Taipei',     60, 'A', 28),
    ('SUP-0007', 'TW Enclosure Solutions',     'Ray Lin',     'ray.lin@twenc.tw',        '+886-4-2255-7700', 'Taiwan', 'Taichung',   45, 'B', 14);

-- ─── Products ────────────────────────────────────────────────
DO $$
DECLARE
    sup1 UUID; sup2 UUID; sup3 UUID; sup4 UUID; sup5 UUID; sup6 UUID; sup7 UUID;
BEGIN
    SELECT supplier_id INTO sup1 FROM erp.suppliers WHERE supplier_code = 'SUP-0001';
    SELECT supplier_id INTO sup2 FROM erp.suppliers WHERE supplier_code = 'SUP-0002';
    SELECT supplier_id INTO sup3 FROM erp.suppliers WHERE supplier_code = 'SUP-0003';
    SELECT supplier_id INTO sup4 FROM erp.suppliers WHERE supplier_code = 'SUP-0004';
    SELECT supplier_id INTO sup5 FROM erp.suppliers WHERE supplier_code = 'SUP-0005';
    SELECT supplier_id INTO sup6 FROM erp.suppliers WHERE supplier_code = 'SUP-0006';
    SELECT supplier_id INTO sup7 FROM erp.suppliers WHERE supplier_code = 'SUP-0007';

    INSERT INTO erp.products
        (product_code, product_name, category_id, primary_supplier_id,
         unit_price, standard_cost, unit_of_measure, lead_time_days, min_order_qty, reorder_point, reorder_qty)
    VALUES
        ('IC-001',  'MCU STM32F103C8T6',      (SELECT category_id FROM erp.product_categories WHERE category_code = 'ELEC-IC'),  sup1,  45.00,  30.00, 'PCS',  21, 100,  500, 1000),
        ('IC-002',  'MCU ESP32-WROOM-32E',    (SELECT category_id FROM erp.product_categories WHERE category_code = 'ELEC-IC'),  sup2,  38.50,  25.00, 'PCS',  14, 100,  800, 2000),
        ('IC-003',  'FPGA XC7A35T-1FTG256C', (SELECT category_id FROM erp.product_categories WHERE category_code = 'ELEC-IC'),  sup1, 320.00, 215.00, 'PCS',  28,  10,   50,  100),
        ('IC-004',  'MCU STM32G071RBT6',      (SELECT category_id FROM erp.product_categories WHERE category_code = 'ELEC-IC'),  sup1,  28.00,  18.50, 'PCS',  21, 100,  600, 1200),
        ('PCB-001', 'PCB 4-Layer 100x80mm',   (SELECT category_id FROM erp.product_categories WHERE category_code = 'ELEC-PCB'), sup3,  18.00,  11.00, 'PCS',  10,  50,  200,  500),
        ('PCB-002', 'PCB 2-Layer 50x50mm',    (SELECT category_id FROM erp.product_categories WHERE category_code = 'ELEC-PCB'), sup3,   5.50,   3.00, 'PCS',  10, 100,  500, 1000),
        ('PCB-003', 'PCB 6-Layer 120x100mm',  (SELECT category_id FROM erp.product_categories WHERE category_code = 'ELEC-PCB'), sup3,  42.00,  28.00, 'PCS',  14,  20,   50,  200),
        ('PSU-001', '5V 3A USB-C Power Module',(SELECT category_id FROM erp.product_categories WHERE category_code = 'ELEC-PSU'),sup6,  55.00,  35.00, 'PCS',  28,  20,  100,  300),
        ('PSU-002', '12V 5A DC Power Supply', (SELECT category_id FROM erp.product_categories WHERE category_code = 'ELEC-PSU'),  sup6,  88.00,  58.00, 'PCS',  28,  10,   50,  150),
        ('FAS-001', 'M3x8 Pan Head Screw',    (SELECT category_id FROM erp.product_categories WHERE category_code = 'MECH-FAS'), sup4,   0.05,   0.03, 'PCS',   7,5000,20000,50000),
        ('FAS-002', 'M4x12 Socket Head Screw',(SELECT category_id FROM erp.product_categories WHERE category_code = 'MECH-FAS'), sup4,   0.08,   0.05, 'PCS',   7,5000,15000,30000),
        ('FAS-003', 'M3 Hex Nut',             (SELECT category_id FROM erp.product_categories WHERE category_code = 'MECH-FAS'), sup4,   0.03,   0.02, 'PCS',   7,5000,20000,50000),
        ('ENC-001', 'ABS Enclosure 120x80x50',(SELECT category_id FROM erp.product_categories WHERE category_code = 'MECH-ENC'), sup7,  65.00,  42.00, 'PCS',  14,  20,   80,  200),
        ('ENC-002', 'Die-Cast Al Enc 160x100x60',(SELECT category_id FROM erp.product_categories WHERE category_code = 'MECH-ENC'),sup7,145.00, 95.00, 'PCS',  14,  10,   30,  100),
        ('CHM-001', 'Lead-Free Solder Wire 1LB',(SELECT category_id FROM erp.product_categories WHERE category_code = 'CHEM-SOL'),sup5, 320.00, 210.00, 'LB',  14,   5,   20,   50),
        ('CHM-002', 'No-Clean Flux Liquid 1L',(SELECT category_id FROM erp.product_categories WHERE category_code = 'CHEM-SOL'),  sup5, 180.00, 115.00, 'L',   14,   5,   15,   40),
        ('SVC-001', 'Annual Hardware Support', (SELECT category_id FROM erp.product_categories WHERE category_code = 'SVC-MNT'),  NULL,5000.00,   NULL, 'YEAR', 0,   1,    0,    0),
        ('SVC-002', 'RF Engineering Service',  (SELECT category_id FROM erp.product_categories WHERE category_code = 'SVC-ENG'),  NULL,8000.00,   NULL, 'HR',   0,   1,    0,    0);
END $$;

-- ─── Inventory (初始庫存) ──────────────────────────────────────
DO $$
BEGIN
    INSERT INTO erp.inventory (product_id, warehouse_id, quantity_on_hand, quantity_reserved, quantity_in_transit)
    SELECT
        p.product_id,
        w.warehouse_id,
        v.qty_on_hand,
        v.qty_reserved,
        v.qty_in_transit
    FROM erp.products p
    JOIN (VALUES
        ('IC-001',  'WH-TPE', 1500,  200,   0),
        ('IC-001',  'WH-TYN',  300,    0, 500),
        ('IC-002',  'WH-TPE', 2200,  150,   0),
        ('IC-003',  'WH-TPE',  300,   50,   0),
        ('IC-004',  'WH-TPE',  850,  100,   0),
        ('PCB-001', 'WH-TPE',  800,  100,   0),
        ('PCB-002', 'WH-TPE', 1200,  200,   0),
        ('PCB-003', 'WH-TPE',  150,   20,   0),
        ('PSU-001', 'WH-TPE',  250,   30,   0),
        ('PSU-002', 'WH-TPE',  120,   10,   0),
        ('FAS-001', 'WH-TPE',50000, 5000,   0),
        ('FAS-002', 'WH-TPE',35000, 3000,   0),
        ('FAS-003', 'WH-TPE',45000, 4000,   0),
        ('ENC-001', 'WH-TXG',  180,   20,   0),
        ('ENC-002', 'WH-TXG',   60,    5,   0),
        ('CHM-001', 'WH-TPE',   80,    5,   0),
        ('CHM-002', 'WH-TPE',   60,    5,   0)
    ) AS v(prod_code, wh_code, qty_on_hand, qty_reserved, qty_in_transit)
        ON p.product_code = v.prod_code
    JOIN erp.warehouses w ON w.warehouse_code = v.wh_code;
END $$;

-- ─── Customers ───────────────────────────────────────────────
INSERT INTO erp.customers
    (customer_code, company_name, contact_name, contact_email, contact_phone,
     country, region, city, customer_tier, credit_limit, payment_term_days) VALUES
    ('CUST-0001', 'TechWave Solutions Co.',     'Alice Wang',   'alice.wang@techwave.tw',    '+886-2-2701-1111', 'Taiwan', 'North',   'Taipei',    'Gold',   500000, 30),
    ('CUST-0002', 'Horizon Manufacturing Ltd.', 'Bob Chen',     'bob.chen@horizon-mfg.com',  '+886-3-380-2222',  'Taiwan', 'North',   'Taoyuan',   'VIP',    800000, 45),
    ('CUST-0003', 'Pacific Electronics Inc.',   'Carol Lin',    'carol.lin@pacific-e.com',   '+886-3-570-3333',  'Taiwan', 'North',   'Hsinchu',   'Gold',   600000, 30),
    ('CUST-0004', 'Sunrise Robotics Corp.',     'David Huang',  'd.huang@sunrise-rob.tw',    '+886-6-270-4444',  'Taiwan', 'South',   'Tainan',    'Silver', 400000, 30),
    ('CUST-0005', 'Delta Automation Systems',   'Emma Cheng',   'emma.c@delta-auto.tw',      '+886-7-330-5555',  'Taiwan', 'South',   'Kaohsiung', 'VIP',    750000, 45),
    ('CUST-0006', 'Alpha Precision Parts',      'Frank Wu',     'frank.wu@alpha-prec.com',   '+886-4-220-6666',  'Taiwan', 'Central', 'Taichung',  'Silver', 350000, 30),
    ('CUST-0007', 'Beta Medical Devices',       'Grace Liao',   'grace.l@beta-med.com.tw',   '+886-2-2881-7777', 'Taiwan', 'North',   'Taipei',    'VIP',    920000, 60),
    ('CUST-0008', 'GreenTech Energy Co.',       'Henry Su',     'h.su@greentech-e.tw',       '+886-2-2558-8888', 'Taiwan', 'North',   'Taipei',    'Gold',   690000, 30),
    ('CUST-0009', 'OmegaTech International',    'Iris Liang',   'iris@omegatech.com',         '+1-408-555-0199', 'USA',    'Export',  'San Jose',  'Silver', 300000, 60),
    ('CUST-0010', 'NovaDrive Systems',          'Jack Ho',      'jack.ho@novadrive.tw',      '+886-4-2358-1010', 'Taiwan', 'Central', 'Taichung',  'Bronze', 200000, 30);

-- ─── Sales Orders ────────────────────────────────────────────
DO $$
DECLARE
    c1 UUID; c2 UUID; c3 UUID; c4 UUID; c5 UUID; c6 UUID; c7 UUID; c8 UUID; c9 UUID;
    p_ic1 UUID; p_ic2 UUID; p_ic3 UUID; p_ic4 UUID;
    p_pcb1 UUID; p_pcb2 UUID; p_pcb3 UUID;
    p_psu1 UUID; p_psu2 UUID;
    p_fas1 UUID; p_enc1 UUID;
    p_svc1 UUID; p_svc2 UUID;
    o UUID;
BEGIN
    SELECT customer_id INTO c1 FROM erp.customers WHERE customer_code = 'CUST-0001';
    SELECT customer_id INTO c2 FROM erp.customers WHERE customer_code = 'CUST-0002';
    SELECT customer_id INTO c3 FROM erp.customers WHERE customer_code = 'CUST-0003';
    SELECT customer_id INTO c4 FROM erp.customers WHERE customer_code = 'CUST-0004';
    SELECT customer_id INTO c5 FROM erp.customers WHERE customer_code = 'CUST-0005';
    SELECT customer_id INTO c6 FROM erp.customers WHERE customer_code = 'CUST-0006';
    SELECT customer_id INTO c7 FROM erp.customers WHERE customer_code = 'CUST-0007';
    SELECT customer_id INTO c8 FROM erp.customers WHERE customer_code = 'CUST-0008';
    SELECT customer_id INTO c9 FROM erp.customers WHERE customer_code = 'CUST-0009';

    SELECT product_id INTO p_ic1  FROM erp.products WHERE product_code = 'IC-001';
    SELECT product_id INTO p_ic2  FROM erp.products WHERE product_code = 'IC-002';
    SELECT product_id INTO p_ic3  FROM erp.products WHERE product_code = 'IC-003';
    SELECT product_id INTO p_ic4  FROM erp.products WHERE product_code = 'IC-004';
    SELECT product_id INTO p_pcb1 FROM erp.products WHERE product_code = 'PCB-001';
    SELECT product_id INTO p_pcb2 FROM erp.products WHERE product_code = 'PCB-002';
    SELECT product_id INTO p_pcb3 FROM erp.products WHERE product_code = 'PCB-003';
    SELECT product_id INTO p_psu1 FROM erp.products WHERE product_code = 'PSU-001';
    SELECT product_id INTO p_psu2 FROM erp.products WHERE product_code = 'PSU-002';
    SELECT product_id INTO p_fas1 FROM erp.products WHERE product_code = 'FAS-001';
    SELECT product_id INTO p_enc1 FROM erp.products WHERE product_code = 'ENC-001';
    SELECT product_id INTO p_svc1 FROM erp.products WHERE product_code = 'SVC-001';
    SELECT product_id INTO p_svc2 FROM erp.products WHERE product_code = 'SVC-002';

    -- ORD-2025-0001: Delivered, Paid (Jan Q1)
    INSERT INTO erp.orders (order_number, customer_id, order_date, required_date, promised_date, shipped_date, delivered_date, status, payment_status, payment_due_date, sales_rep, sales_channel, delivery_term, subtotal, tax_amount, total_amount)
    VALUES ('ORD-2025-0001', c1, '2025-01-10', '2025-01-25', '2025-01-22', '2025-01-20', '2025-01-24', 'delivered', 'paid', '2025-02-09', 'Alice Sales', 'Direct', 'EXW', 14500.00, 725.00, 15225.00) RETURNING order_id INTO o;
    INSERT INTO erp.order_items (order_id, line_number, product_id, quantity, unit_price, standard_cost) VALUES
        (o, 1, p_ic1,  200, 45.00, 30.00),
        (o, 2, p_pcb1,  50, 18.00, 11.00),
        (o, 3, p_svc1,   1, 5000.00, NULL);

    -- ORD-2025-0002: Delivered, Paid (Jan Q1)
    INSERT INTO erp.orders (order_number, customer_id, order_date, required_date, promised_date, shipped_date, delivered_date, status, payment_status, payment_due_date, sales_rep, sales_channel, delivery_term, subtotal, tax_amount, total_amount)
    VALUES ('ORD-2025-0002', c2, '2025-01-15', '2025-01-30', '2025-01-28', '2025-01-26', '2025-01-30', 'delivered', 'paid', '2025-03-01', 'Bob Sales', 'Direct', 'FOB', 10175.00, 508.75, 10683.75) RETURNING order_id INTO o;
    INSERT INTO erp.order_items (order_id, line_number, product_id, quantity, unit_price, standard_cost) VALUES
        (o, 1, p_ic2, 150, 38.50, 25.00),
        (o, 2, p_ic3,  10, 320.00, 215.00),
        (o, 3, p_pcb2, 200, 5.50, 3.00);

    -- ORD-2025-0003: Delivered, Paid (Feb)
    INSERT INTO erp.orders (order_number, customer_id, order_date, required_date, promised_date, shipped_date, delivered_date, status, payment_status, payment_due_date, sales_rep, sales_channel, delivery_term, subtotal, tax_amount, total_amount)
    VALUES ('ORD-2025-0003', c3, '2025-02-05', '2025-02-22', '2025-02-20', '2025-02-18', '2025-02-22', 'delivered', 'paid', '2025-03-07', 'Alice Sales', 'Partner', 'EXW', 25160.00, 1258.00, 26418.00) RETURNING order_id INTO o;
    INSERT INTO erp.order_items (order_id, line_number, product_id, quantity, unit_price, standard_cost) VALUES
        (o, 1, p_ic3,  60, 320.00, 215.00),
        (o, 2, p_ic1, 200,  45.00,  30.00),
        (o, 3, p_pcb3,  20,  42.00,  28.00),
        (o, 4, p_psu1,  30,  55.00,  35.00);

    -- ORD-2025-0004: Delivered, Overdue payment (Mar)
    INSERT INTO erp.orders (order_number, customer_id, order_date, required_date, promised_date, shipped_date, delivered_date, status, payment_status, payment_due_date, sales_rep, sales_channel, delivery_term, subtotal, tax_amount, total_amount)
    VALUES ('ORD-2025-0004', c7, '2025-03-10', '2025-03-28', '2025-03-25', '2025-03-22', '2025-03-28', 'delivered', 'overdue', '2025-05-09', 'Carol Sales', 'Direct', 'CIF', 35200.00, 1760.00, 36960.00) RETURNING order_id INTO o;
    INSERT INTO erp.order_items (order_id, line_number, product_id, quantity, unit_price, standard_cost, discount_pct) VALUES
        (o, 1, p_ic3, 100, 320.00, 215.00, 0.05),
        (o, 2, p_psu2,  40,  88.00,  58.00, 0.00),
        (o, 3, p_svc2,   1,8000.00,   NULL, 0.00);

    -- ORD-2025-0005: Delivered, Paid (Apr-Jun)
    INSERT INTO erp.orders (order_number, customer_id, order_date, required_date, promised_date, shipped_date, delivered_date, status, payment_status, payment_due_date, sales_rep, sales_channel, delivery_term, subtotal, discount_amount, tax_amount, total_amount)
    VALUES ('ORD-2025-0006', c5, '2025-07-01', '2025-07-18', '2025-07-16', '2025-07-14', '2025-07-18', 'delivered', 'paid', '2025-08-15', 'Bob Sales', 'Direct', 'EXW', 32000.00, 1600.00, 1520.00, 31920.00) RETURNING order_id INTO o;
    INSERT INTO erp.order_items (order_id, line_number, product_id, quantity, unit_price, standard_cost, discount_pct) VALUES
        (o, 1, p_ic3, 100, 320.00, 215.00, 0.05);

    -- ORD-2025-0006: Delivered, Paid (Jul-Sep Q3)
    INSERT INTO erp.orders (order_number, customer_id, order_date, required_date, promised_date, shipped_date, delivered_date, status, payment_status, payment_due_date, sales_rep, sales_channel, delivery_term, subtotal, tax_amount, total_amount)
    VALUES ('ORD-2025-0007', c2, '2025-08-12', '2025-08-28', '2025-08-26', '2025-08-25', '2025-08-28', 'delivered', 'paid', '2025-10-11', 'Alice Sales', 'Direct', 'FOB', 13750.00, 687.50, 14437.50) RETURNING order_id INTO o;
    INSERT INTO erp.order_items (order_id, line_number, product_id, quantity, unit_price, standard_cost) VALUES
        (o, 1, p_ic1, 200, 45.00, 30.00),
        (o, 2, p_ic4, 150, 28.00, 18.50);

    -- ORD-2025-0008: Delivered, Paid (Oct Q4)
    INSERT INTO erp.orders (order_number, customer_id, order_date, required_date, promised_date, shipped_date, delivered_date, status, payment_status, payment_due_date, sales_rep, sales_channel, delivery_term, subtotal, tax_amount, total_amount)
    VALUES ('ORD-2025-0008', c9, '2025-10-08', '2025-10-25', '2025-10-22', '2025-10-20', '2025-10-25', 'delivered', 'paid', '2025-12-07', 'Carol Sales', 'Partner', 'CIF', 19250.00, 962.50, 20212.50) RETURNING order_id INTO o;
    INSERT INTO erp.order_items (order_id, line_number, product_id, quantity, unit_price, standard_cost) VALUES
        (o, 1, p_ic2, 300, 38.50, 25.00),
        (o, 2, p_pcb1, 200, 18.00, 11.00),
        (o, 3, p_enc1,  30, 65.00, 42.00);

    -- ORD-2025-0009: Cancelled (Nov)
    INSERT INTO erp.orders (order_number, customer_id, order_date, status, payment_status, sales_rep, sales_channel, subtotal, tax_amount, total_amount)
    VALUES ('ORD-2025-0009', c4, '2025-11-03', 'cancelled', 'voided', 'Bob Sales', 'Direct', 9600.00, 480.00, 10080.00) RETURNING order_id INTO o;
    INSERT INTO erp.order_items (order_id, line_number, product_id, quantity, unit_price, standard_cost) VALUES
        (o, 1, p_ic3, 30, 320.00, 215.00);

    -- ORD-2025-0010: Shipped (Nov-Dec)
    INSERT INTO erp.orders (order_number, customer_id, order_date, required_date, promised_date, shipped_date, status, payment_status, payment_due_date, sales_rep, sales_channel, delivery_term, subtotal, tax_amount, total_amount)
    VALUES ('ORD-2025-0010', c8, '2025-11-20', '2025-12-05', '2025-12-03', '2025-12-02', 'shipped', 'unpaid', '2025-12-20', 'Carol Sales', 'Direct', 'EXW', 15400.00, 770.00, 16170.00) RETURNING order_id INTO o;
    INSERT INTO erp.order_items (order_id, line_number, product_id, quantity, unit_price, standard_cost) VALUES
        (o, 1, p_ic1, 200, 45.00, 30.00),
        (o, 2, p_psu1,  80, 55.00, 35.00);

    -- ORD-2026-0001: Confirmed (2026 Q1, current)
    INSERT INTO erp.orders (order_number, customer_id, order_date, required_date, promised_date, status, payment_status, payment_due_date, sales_rep, sales_channel, delivery_term, subtotal, tax_amount, total_amount)
    VALUES ('ORD-2026-0001', c5, '2026-03-01', '2026-03-20', '2026-03-18', 'confirmed', 'unpaid', '2026-04-15', 'Bob Sales', 'Direct', 'EXW', 27040.00, 1352.00, 28392.00) RETURNING order_id INTO o;
    INSERT INTO erp.order_items (order_id, line_number, product_id, quantity, unit_price, standard_cost) VALUES
        (o, 1, p_ic3,  50, 320.00, 215.00),
        (o, 2, p_ic1, 300,  45.00,  30.00),
        (o, 3, p_pcb3,  80,  42.00,  28.00);

    -- ORD-2026-0002: Draft (2026 Q1, current)
    INSERT INTO erp.orders (order_number, customer_id, order_date, status, payment_status, sales_rep, sales_channel, subtotal, tax_amount, total_amount)
    VALUES ('ORD-2026-0002', c6, '2026-03-10', 'draft', 'unpaid', 'Alice Sales', 'Partner', 8250.00, 412.50, 8662.50) RETURNING order_id INTO o;
    INSERT INTO erp.order_items (order_id, line_number, product_id, quantity, unit_price, standard_cost) VALUES
        (o, 1, p_ic4, 200, 28.00, 18.50),
        (o, 2, p_pcb2, 300,  5.50,  3.00);
END $$;

-- ─── Purchase Orders ──────────────────────────────────────────
DO $$
DECLARE
    sup1 UUID; sup2 UUID; sup3 UUID; sup4 UUID; sup5 UUID; sup6 UUID; sup7 UUID;
    p_ic1 UUID; p_ic2 UUID; p_ic3 UUID; p_ic4 UUID;
    p_pcb1 UUID; p_pcb2 UUID; p_pcb3 UUID;
    p_psu1 UUID; p_psu2 UUID;
    p_fas1 UUID; p_fas2 UUID; p_fas3 UUID;
    p_enc1 UUID; p_enc2 UUID;
    p_chm1 UUID; p_chm2 UUID;
    po1 UUID; po2 UUID; po3 UUID; po4 UUID; po5 UUID;
    po6 UUID; po7 UUID; po8 UUID; po9 UUID; po10 UUID;
    wh_tpe INT; wh_tyn INT; wh_txg INT;
    gr UUID;
    poi1 UUID; poi2 UUID; poi3 UUID;
BEGIN
    SELECT supplier_id INTO sup1 FROM erp.suppliers WHERE supplier_code = 'SUP-0001';
    SELECT supplier_id INTO sup2 FROM erp.suppliers WHERE supplier_code = 'SUP-0002';
    SELECT supplier_id INTO sup3 FROM erp.suppliers WHERE supplier_code = 'SUP-0003';
    SELECT supplier_id INTO sup4 FROM erp.suppliers WHERE supplier_code = 'SUP-0004';
    SELECT supplier_id INTO sup5 FROM erp.suppliers WHERE supplier_code = 'SUP-0005';
    SELECT supplier_id INTO sup6 FROM erp.suppliers WHERE supplier_code = 'SUP-0006';
    SELECT supplier_id INTO sup7 FROM erp.suppliers WHERE supplier_code = 'SUP-0007';

    SELECT product_id INTO p_ic1  FROM erp.products WHERE product_code = 'IC-001';
    SELECT product_id INTO p_ic2  FROM erp.products WHERE product_code = 'IC-002';
    SELECT product_id INTO p_ic3  FROM erp.products WHERE product_code = 'IC-003';
    SELECT product_id INTO p_ic4  FROM erp.products WHERE product_code = 'IC-004';
    SELECT product_id INTO p_pcb1 FROM erp.products WHERE product_code = 'PCB-001';
    SELECT product_id INTO p_pcb2 FROM erp.products WHERE product_code = 'PCB-002';
    SELECT product_id INTO p_pcb3 FROM erp.products WHERE product_code = 'PCB-003';
    SELECT product_id INTO p_psu1 FROM erp.products WHERE product_code = 'PSU-001';
    SELECT product_id INTO p_psu2 FROM erp.products WHERE product_code = 'PSU-002';
    SELECT product_id INTO p_fas1 FROM erp.products WHERE product_code = 'FAS-001';
    SELECT product_id INTO p_fas2 FROM erp.products WHERE product_code = 'FAS-002';
    SELECT product_id INTO p_fas3 FROM erp.products WHERE product_code = 'FAS-003';
    SELECT product_id INTO p_enc1 FROM erp.products WHERE product_code = 'ENC-001';
    SELECT product_id INTO p_enc2 FROM erp.products WHERE product_code = 'ENC-002';
    SELECT product_id INTO p_chm1 FROM erp.products WHERE product_code = 'CHM-001';
    SELECT product_id INTO p_chm2 FROM erp.products WHERE product_code = 'CHM-002';

    SELECT warehouse_id INTO wh_tpe FROM erp.warehouses WHERE warehouse_code = 'WH-TPE';
    SELECT warehouse_id INTO wh_tyn FROM erp.warehouses WHERE warehouse_code = 'WH-TYN';
    SELECT warehouse_id INTO wh_txg FROM erp.warehouses WHERE warehouse_code = 'WH-TXG';

    -- PO-2025-0001: STM32 ICs - Fully Received, Closed
    INSERT INTO erp.purchase_orders (po_number, supplier_id, buyer, order_date, expected_date, actual_date, status, payment_term_days, subtotal, tax_amount, total_amount)
    VALUES ('PO-2025-0001', sup1, 'Buyer Amy', '2025-01-02', '2025-01-23', '2025-01-21', 'closed', 60, 63000.00, 3150.00, 66150.00) RETURNING po_id INTO po1;
    INSERT INTO erp.purchase_order_items (po_id, line_number, product_id, quantity_ordered, quantity_received, unit_cost)
    VALUES (po1, 1, p_ic1, 2000, 2000, 30.00), (po1, 2, p_ic4, 500, 500, 18.50);
    -- GR for PO1
    INSERT INTO erp.goods_receipts (gr_number, po_id, warehouse_id, receipt_date, status, received_by)
    VALUES ('GR-2025-0001', po1, wh_tpe, '2025-01-21', 'posted', 'Warehouse Tom') RETURNING gr_id INTO gr;
    INSERT INTO erp.goods_receipt_items (gr_id, po_item_id, line_number, product_id, quantity_received, quantity_accepted, quantity_rejected, unit_cost)
    SELECT gr, poi.po_item_id, poi.line_number, poi.product_id, poi.quantity_received, poi.quantity_received, 0, poi.unit_cost
    FROM erp.purchase_order_items poi WHERE poi.po_id = po1;

    -- PO-2025-0002: PCBs - Fully Received, Closed
    INSERT INTO erp.purchase_orders (po_number, supplier_id, buyer, order_date, expected_date, actual_date, status, payment_term_days, subtotal, tax_amount, total_amount)
    VALUES ('PO-2025-0002', sup3, 'Buyer Amy', '2025-01-08', '2025-01-18', '2025-01-17', 'closed', 30, 20000.00, 1000.00, 21000.00) RETURNING po_id INTO po2;
    INSERT INTO erp.purchase_order_items (po_id, line_number, product_id, quantity_ordered, quantity_received, unit_cost)
    VALUES (po2, 1, p_pcb1, 500, 500, 11.00), (po2, 2, p_pcb2, 1000, 1000, 3.00), (po2, 3, p_pcb3, 100, 100, 28.00);
    INSERT INTO erp.goods_receipts (gr_number, po_id, warehouse_id, receipt_date, status, received_by)
    VALUES ('GR-2025-0002', po2, wh_tpe, '2025-01-17', 'posted', 'Warehouse Tom') RETURNING gr_id INTO gr;
    INSERT INTO erp.goods_receipt_items (gr_id, po_item_id, line_number, product_id, quantity_received, quantity_accepted, quantity_rejected, unit_cost)
    SELECT gr, poi.po_item_id, poi.line_number, poi.product_id, poi.quantity_received, poi.quantity_received, 0, poi.unit_cost
    FROM erp.purchase_order_items poi WHERE poi.po_id = po2;

    -- PO-2025-0003: ESP32 ICs - Partially Received (got 1800 of 2000, 200 pending)
    INSERT INTO erp.purchase_orders (po_number, supplier_id, buyer, order_date, expected_date, actual_date, status, payment_term_days, subtotal, tax_amount, total_amount)
    VALUES ('PO-2025-0003', sup2, 'Buyer Amy', '2025-02-15', '2025-03-01', '2025-03-02', 'partial_received', 45, 50000.00, 2500.00, 52500.00) RETURNING po_id INTO po3;
    INSERT INTO erp.purchase_order_items (po_id, line_number, product_id, quantity_ordered, quantity_received, unit_cost)
    VALUES (po3, 1, p_ic2, 2000, 1800, 25.00);
    INSERT INTO erp.goods_receipts (gr_number, po_id, warehouse_id, receipt_date, status, received_by, notes)
    VALUES ('GR-2025-0003', po3, wh_tpe, '2025-03-02', 'posted', 'Warehouse Tom', 'Partial delivery: 1800/2000 units received. Supplier confirmed balance by 2025-03-15.') RETURNING gr_id INTO gr;
    INSERT INTO erp.goods_receipt_items (gr_id, po_item_id, line_number, product_id, quantity_received, quantity_accepted, quantity_rejected, unit_cost)
    SELECT gr, poi.po_item_id, poi.line_number, poi.product_id, 1800, 1800, 0, poi.unit_cost
    FROM erp.purchase_order_items poi WHERE poi.po_id = po3;

    -- PO-2025-0004: Fasteners & Screws - Fully Received with partial rejection
    INSERT INTO erp.purchase_orders (po_number, supplier_id, buyer, order_date, expected_date, actual_date, status, payment_term_days, subtotal, tax_amount, total_amount)
    VALUES ('PO-2025-0004', sup4, 'Buyer Ben', '2025-03-01', '2025-03-08', '2025-03-08', 'fully_received', 30, 4500.00, 225.00, 4725.00) RETURNING po_id INTO po4;
    INSERT INTO erp.purchase_order_items (po_id, line_number, product_id, quantity_ordered, quantity_received, unit_cost)
    VALUES (po4, 1, p_fas1, 50000, 50000, 0.03), (po4, 2, p_fas2, 30000, 30000, 0.05), (po4, 3, p_fas3, 50000, 50000, 0.02);
    INSERT INTO erp.goods_receipts (gr_number, po_id, warehouse_id, receipt_date, status, received_by, notes)
    VALUES ('GR-2025-0004', po4, wh_tpe, '2025-03-08', 'posted', 'Warehouse Sue', '500 pcs M4x12 Screw rejected due to dimension out of spec') RETURNING gr_id INTO gr;
    INSERT INTO erp.goods_receipt_items (gr_id, po_item_id, line_number, product_id, quantity_received, quantity_accepted, quantity_rejected, unit_cost)
    SELECT gr, poi.po_item_id, poi.line_number, poi.product_id,
        poi.quantity_received,
        CASE poi.line_number WHEN 2 THEN 29500 ELSE poi.quantity_received END,
        CASE poi.line_number WHEN 2 THEN 500 ELSE 0 END,
        poi.unit_cost
    FROM erp.purchase_order_items poi WHERE poi.po_id = po4;

    -- PO-2025-0005: Enclosures - Fully Received
    INSERT INTO erp.purchase_orders (po_number, supplier_id, buyer, order_date, expected_date, actual_date, status, payment_term_days, subtotal, tax_amount, total_amount)
    VALUES ('PO-2025-0005', sup7, 'Buyer Ben', '2025-04-10', '2025-04-24', '2025-04-24', 'fully_received', 45, 20900.00, 1045.00, 21945.00) RETURNING po_id INTO po5;
    INSERT INTO erp.purchase_order_items (po_id, line_number, product_id, quantity_ordered, quantity_received, unit_cost)
    VALUES (po5, 1, p_enc1, 200, 200, 42.00), (po5, 2, p_enc2, 70, 70, 95.00);
    INSERT INTO erp.goods_receipts (gr_number, po_id, warehouse_id, receipt_date, status, received_by)
    VALUES ('GR-2025-0005', po5, wh_txg, '2025-04-24', 'posted', 'Warehouse WC') RETURNING gr_id INTO gr;
    INSERT INTO erp.goods_receipt_items (gr_id, po_item_id, line_number, product_id, quantity_received, quantity_accepted, quantity_rejected, unit_cost)
    SELECT gr, poi.po_item_id, poi.line_number, poi.product_id, poi.quantity_received, poi.quantity_received, 0, poi.unit_cost
    FROM erp.purchase_order_items poi WHERE poi.po_id = po5;

    -- PO-2025-0006: FPGA restock - Fully Received (Q3)
    INSERT INTO erp.purchase_orders (po_number, supplier_id, buyer, order_date, expected_date, actual_date, status, payment_term_days, subtotal, tax_amount, total_amount)
    VALUES ('PO-2025-0006', sup1, 'Buyer Amy', '2025-06-15', '2025-07-13', '2025-07-11', 'fully_received', 60, 32250.00, 1612.50, 33862.50) RETURNING po_id INTO po6;
    INSERT INTO erp.purchase_order_items (po_id, line_number, product_id, quantity_ordered, quantity_received, unit_cost)
    VALUES (po6, 1, p_ic3, 150, 150, 215.00);
    INSERT INTO erp.goods_receipts (gr_number, po_id, warehouse_id, receipt_date, status, received_by)
    VALUES ('GR-2025-0006', po6, wh_tpe, '2025-07-11', 'posted', 'Warehouse Tom') RETURNING gr_id INTO gr;
    INSERT INTO erp.goods_receipt_items (gr_id, po_item_id, line_number, product_id, quantity_received, quantity_accepted, quantity_rejected, unit_cost)
    SELECT gr, poi.po_item_id, poi.line_number, poi.product_id, poi.quantity_received, poi.quantity_received, 0, poi.unit_cost
    FROM erp.purchase_order_items poi WHERE poi.po_id = po6;

    -- PO-2025-0007: Power Supplies (Q4)
    INSERT INTO erp.purchase_orders (po_number, supplier_id, buyer, order_date, expected_date, actual_date, status, payment_term_days, subtotal, tax_amount, total_amount)
    VALUES ('PO-2025-0007', sup6, 'Buyer Ben', '2025-09-20', '2025-10-18', '2025-10-19', 'fully_received', 60, 25050.00, 1252.50, 26302.50) RETURNING po_id INTO po7;
    INSERT INTO erp.purchase_order_items (po_id, line_number, product_id, quantity_ordered, quantity_received, unit_cost)
    VALUES (po7, 1, p_psu1, 300, 300, 35.00), (po7, 2, p_psu2, 150, 150, 58.00);
    INSERT INTO erp.goods_receipts (gr_number, po_id, warehouse_id, receipt_date, status, received_by, notes)
    VALUES ('GR-2025-0007', po7, wh_tpe, '2025-10-19', 'posted', 'Warehouse Tom', 'Delayed by 1 day due to logistics issue') RETURNING gr_id INTO gr;
    INSERT INTO erp.goods_receipt_items (gr_id, po_item_id, line_number, product_id, quantity_received, quantity_accepted, quantity_rejected, unit_cost)
    SELECT gr, poi.po_item_id, poi.line_number, poi.product_id, poi.quantity_received, poi.quantity_received, 0, poi.unit_cost
    FROM erp.purchase_order_items poi WHERE poi.po_id = po7;

    -- PO-2025-0008: Chemical materials (Q4)
    INSERT INTO erp.purchase_orders (po_number, supplier_id, buyer, order_date, expected_date, actual_date, status, payment_term_days, subtotal, tax_amount, total_amount)
    VALUES ('PO-2025-0008', sup5, 'Buyer Amy', '2025-10-15', '2025-10-29', '2025-10-28', 'fully_received', 30, 11750.00, 587.50, 12337.50) RETURNING po_id INTO po8;
    INSERT INTO erp.purchase_order_items (po_id, line_number, product_id, quantity_ordered, quantity_received, unit_cost)
    VALUES (po8, 1, p_chm1, 30, 30, 210.00), (po8, 2, p_chm2, 40, 40, 115.00);
    INSERT INTO erp.goods_receipts (gr_number, po_id, warehouse_id, receipt_date, status, received_by)
    VALUES ('GR-2025-0008', po8, wh_tpe, '2025-10-28', 'posted', 'Warehouse Sue') RETURNING gr_id INTO gr;
    INSERT INTO erp.goods_receipt_items (gr_id, po_item_id, line_number, product_id, quantity_received, quantity_accepted, quantity_rejected, unit_cost)
    SELECT gr, poi.po_item_id, poi.line_number, poi.product_id, poi.quantity_received, poi.quantity_received, 0, poi.unit_cost
    FROM erp.purchase_order_items poi WHERE poi.po_id = po8;

    -- PO-2026-0001: STM32 ICs restock - Confirmed, awaiting delivery (current)
    INSERT INTO erp.purchase_orders (po_number, supplier_id, buyer, order_date, expected_date, status, payment_term_days, subtotal, tax_amount, total_amount)
    VALUES ('PO-2026-0001', sup1, 'Buyer Amy', '2026-03-01', '2026-03-22', 'confirmed', 60, 65250.00, 3262.50, 68512.50) RETURNING po_id INTO po9;
    INSERT INTO erp.purchase_order_items (po_id, line_number, product_id, quantity_ordered, quantity_received, unit_cost)
    VALUES (po9, 1, p_ic1, 2000, 0, 30.00), (po9, 2, p_ic4, 1500, 0, 18.50);

    -- PO-2026-0002: PCBs - Draft (current)
    INSERT INTO erp.purchase_orders (po_number, supplier_id, buyer, order_date, expected_date, status, payment_term_days, subtotal, tax_amount, total_amount)
    VALUES ('PO-2026-0002', sup3, 'Buyer Ben', '2026-03-10', '2026-03-20', 'draft', 30, 14800.00, 740.00, 15540.00) RETURNING po_id INTO po10;
    INSERT INTO erp.purchase_order_items (po_id, line_number, product_id, quantity_ordered, quantity_received, unit_cost)
    VALUES (po10, 1, p_pcb1, 500, 0, 11.00), (po10, 2, p_pcb3, 200, 0, 28.00);
END $$;
