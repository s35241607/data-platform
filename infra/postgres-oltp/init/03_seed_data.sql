-- ============================================================
-- PostgreSQL OLTP: Seed Data (ERP)
-- ============================================================

-- ─── Product Categories ──────────────────────────────────────
INSERT INTO erp.product_categories (category_code, category_name, parent_id) VALUES
    ('ELEC',   'Electronics',         NULL),
    ('MECH',   'Mechanical Parts',    NULL),
    ('CHEM',   'Chemical & Material', NULL),
    ('SVC',    'Services',            NULL);

INSERT INTO erp.product_categories (category_code, category_name, parent_id) VALUES
    ('ELEC-IC', 'Integrated Circuits',  (SELECT category_id FROM erp.product_categories WHERE category_code = 'ELEC')),
    ('ELEC-PCB','PCB & Boards',         (SELECT category_id FROM erp.product_categories WHERE category_code = 'ELEC')),
    ('MECH-FAS','Fasteners',            (SELECT category_id FROM erp.product_categories WHERE category_code = 'MECH')),
    ('SVC-MNT', 'Maintenance Service',  (SELECT category_id FROM erp.product_categories WHERE category_code = 'SVC'));

-- ─── Products ────────────────────────────────────────────────
INSERT INTO erp.products (product_code, product_name, category_id, unit_price, cost_price, unit_of_measure) VALUES
    ('IC-001', 'MCU STM32F103',     (SELECT category_id FROM erp.product_categories WHERE category_code = 'ELEC-IC'),  45.00,  32.00, 'PCS'),
    ('IC-002', 'MCU ESP32-WROOM',   (SELECT category_id FROM erp.product_categories WHERE category_code = 'ELEC-IC'),  38.50,  27.00, 'PCS'),
    ('IC-003', 'FPGA XC7A35T',      (SELECT category_id FROM erp.product_categories WHERE category_code = 'ELEC-IC'), 320.00, 240.00, 'PCS'),
    ('PCB-001','PCB 4-Layer 100x80',(SELECT category_id FROM erp.product_categories WHERE category_code = 'ELEC-PCB'), 18.00,  12.50, 'PCS'),
    ('PCB-002','PCB 2-Layer 50x50', (SELECT category_id FROM erp.product_categories WHERE category_code = 'ELEC-PCB'),  5.50,   3.20, 'PCS'),
    ('FAS-001','M3x8 Screw',        (SELECT category_id FROM erp.product_categories WHERE category_code = 'MECH-FAS'),  0.05,   0.03, 'PCS'),
    ('FAS-002','M4x12 Screw',       (SELECT category_id FROM erp.product_categories WHERE category_code = 'MECH-FAS'),  0.08,   0.05, 'PCS'),
    ('SVC-001','Annual Maintenance', (SELECT category_id FROM erp.product_categories WHERE category_code = 'SVC-MNT'), 5000.00, NULL, 'YEAR');

-- ─── Inventory ───────────────────────────────────────────────
INSERT INTO erp.inventory (product_id, warehouse_code, quantity_on_hand, quantity_reserved)
SELECT p.product_id, 'WH-001',
    CASE p.product_code
        WHEN 'IC-001' THEN 1500 WHEN 'IC-002' THEN 2200 WHEN 'IC-003' THEN 300
        WHEN 'PCB-001' THEN 800 WHEN 'PCB-002' THEN 1200
        WHEN 'FAS-001' THEN 50000 WHEN 'FAS-002' THEN 35000
        WHEN 'SVC-001' THEN 999 ELSE 0
    END,
    CASE p.product_code
        WHEN 'IC-001' THEN 200 WHEN 'IC-002' THEN 150 WHEN 'IC-003' THEN 50
        WHEN 'PCB-001' THEN 100 WHEN 'PCB-002' THEN 200
        WHEN 'FAS-001' THEN 5000 WHEN 'FAS-002' THEN 3000
        ELSE 0
    END
FROM erp.products p;

-- ─── Customers ───────────────────────────────────────────────
INSERT INTO erp.customers (customer_code, company_name, contact_name, contact_email, country, city, credit_limit) VALUES
    ('CUST-0001', 'TechWave Solutions Co.',     'Alice Wang',   'alice.wang@techwave.tw',   'Taiwan', 'Taipei',   500000),
    ('CUST-0002', 'Horizon Manufacturing Ltd.', 'Bob Chen',     'bob.chen@horizon-mfg.com', 'Taiwan', 'Taoyuan',  800000),
    ('CUST-0003', 'Pacific Electronics Inc.',   'Carol Lin',    'carol.lin@pacific-e.com',  'Taiwan', 'Hsinchu',  600000),
    ('CUST-0004', 'Sunrise Robotics Corp.',     'David Huang',  'd.huang@sunrise-rob.tw',   'Taiwan', 'Tainan',   400000),
    ('CUST-0005', 'Delta Automation Systems',   'Emma Cheng',   'emma.c@delta-auto.tw',     'Taiwan', 'Kaohsiung',750000),
    ('CUST-0006', 'Alpha Precision Parts',      'Frank Wu',     'frank.wu@alpha-prec.com',  'Taiwan', 'Taichung', 350000),
    ('CUST-0007', 'Beta Medical Devices',       'Grace Liao',   'grace.l@beta-med.com.tw',  'Taiwan', 'Taipei',   920000),
    ('CUST-0008', 'GreenTech Energy Co.',       'Henry Su',     'h.su@greentech-e.tw',      'Taiwan', 'Taipei',   690000);

-- ─── Orders ──────────────────────────────────────────────────
-- Helper: create orders at different statuses and dates
DO $$
DECLARE
    c1 UUID; c2 UUID; c3 UUID; c4 UUID; c5 UUID;
    p1 UUID; p2 UUID; p3 UUID; p4 UUID; p5 UUID; p8 UUID;
    o1 UUID; o2 UUID; o3 UUID; o4 UUID; o5 UUID;
    o6 UUID; o7 UUID; o8 UUID; o9 UUID; o10 UUID;
BEGIN
    SELECT customer_id INTO c1 FROM erp.customers WHERE customer_code = 'CUST-0001';
    SELECT customer_id INTO c2 FROM erp.customers WHERE customer_code = 'CUST-0002';
    SELECT customer_id INTO c3 FROM erp.customers WHERE customer_code = 'CUST-0003';
    SELECT customer_id INTO c4 FROM erp.customers WHERE customer_code = 'CUST-0004';
    SELECT customer_id INTO c5 FROM erp.customers WHERE customer_code = 'CUST-0005';

    SELECT product_id INTO p1 FROM erp.products WHERE product_code = 'IC-001';
    SELECT product_id INTO p2 FROM erp.products WHERE product_code = 'IC-002';
    SELECT product_id INTO p3 FROM erp.products WHERE product_code = 'IC-003';
    SELECT product_id INTO p4 FROM erp.products WHERE product_code = 'PCB-001';
    SELECT product_id INTO p5 FROM erp.products WHERE product_code = 'PCB-002';
    SELECT product_id INTO p8 FROM erp.products WHERE product_code = 'SVC-001';

    -- Order 1: Delivered
    INSERT INTO erp.orders (order_number, customer_id, order_date, required_date, shipped_date, status, sales_rep,
        subtotal, tax_amount, total_amount)
    VALUES ('ORD-2025-0001', c1, '2025-01-10', '2025-01-20', '2025-01-18', 'delivered', 'Sales A',
        13500.00, 675.00, 14175.00) RETURNING order_id INTO o1;
    INSERT INTO erp.order_items (order_id, line_number, product_id, quantity, unit_price) VALUES
        (o1, 1, p1, 200, 45.00), (o1, 2, p4, 50, 18.00), (o1, 3, p8, 1, 5000.00);

    -- Order 2: Delivered
    INSERT INTO erp.orders (order_number, customer_id, order_date, required_date, shipped_date, status, sales_rep,
        subtotal, tax_amount, total_amount)
    VALUES ('ORD-2025-0002', c2, '2025-01-15', '2025-01-28', '2025-01-25', 'delivered', 'Sales B',
        9570.00, 478.50, 10048.50) RETURNING order_id INTO o2;
    INSERT INTO erp.order_items (order_id, line_number, product_id, quantity, unit_price) VALUES
        (o2, 1, p2, 150, 38.50), (o2, 2, p3, 10, 320.00), (o2, 3, p5, 200, 5.50);

    -- Order 3: Shipped
    INSERT INTO erp.orders (order_number, customer_id, order_date, required_date, shipped_date, status, sales_rep,
        subtotal, tax_amount, total_amount)
    VALUES ('ORD-2025-0003', c3, '2025-02-05', '2025-02-20', '2025-02-18', 'shipped', 'Sales A',
        22400.00, 1120.00, 23520.00) RETURNING order_id INTO o3;
    INSERT INTO erp.order_items (order_id, line_number, product_id, quantity, unit_price) VALUES
        (o3, 1, p3, 60, 320.00), (o3, 2, p1, 200, 45.00), (o3, 3, p4, 100, 18.00);

    -- Order 4: Processing
    INSERT INTO erp.orders (order_number, customer_id, order_date, required_date, status, sales_rep,
        subtotal, tax_amount, total_amount)
    VALUES ('ORD-2025-0004', c4, '2025-02-20', '2025-03-05', 'processing', 'Sales C',
        7700.00, 385.00, 8085.00) RETURNING order_id INTO o4;
    INSERT INTO erp.order_items (order_id, line_number, product_id, quantity, unit_price) VALUES
        (o4, 1, p2, 200, 38.50);

    -- Order 5: Confirmed
    INSERT INTO erp.orders (order_number, customer_id, order_date, required_date, status, sales_rep,
        subtotal, tax_amount, total_amount)
    VALUES ('ORD-2025-0005', c5, '2025-02-25', '2025-03-10', 'confirmed', 'Sales B',
        5690.00, 284.50, 5974.50) RETURNING order_id INTO o5;
    INSERT INTO erp.order_items (order_id, line_number, product_id, quantity, unit_price) VALUES
        (o5, 1, p1, 100, 45.00), (o5, 2, p5, 130, 5.50);

    -- Order 6: Delivered (Q3 2025)
    INSERT INTO erp.orders (order_number, customer_id, order_date, required_date, shipped_date, status, sales_rep,
        subtotal, discount_amount, tax_amount, total_amount)
    VALUES ('ORD-2025-0006', c1, '2025-07-01', '2025-07-15', '2025-07-12', 'delivered', 'Sales A',
        32000.00, 1600.00, 1520.00, 31920.00) RETURNING order_id INTO o6;
    INSERT INTO erp.order_items (order_id, line_number, product_id, quantity, unit_price, discount_pct) VALUES
        (o6, 1, p3, 100, 320.00, 0.05);

    -- Order 7: Delivered (Q3 2025)
    INSERT INTO erp.orders (order_number, customer_id, order_date, required_date, shipped_date, status, sales_rep,
        subtotal, tax_amount, total_amount)
    VALUES ('ORD-2025-0007', c2, '2025-08-10', '2025-08-25', '2025-08-22', 'delivered', 'Sales C',
        11250.00, 562.50, 11812.50) RETURNING order_id INTO o7;
    INSERT INTO erp.order_items (order_id, line_number, product_id, quantity, unit_price) VALUES
        (o7, 1, p1, 250, 45.00);

    -- Order 8: Delivered (Q4 2025)
    INSERT INTO erp.orders (order_number, customer_id, order_date, required_date, shipped_date, status, sales_rep,
        subtotal, tax_amount, total_amount)
    VALUES ('ORD-2025-0008', c3, '2025-10-05', '2025-10-20', '2025-10-16', 'delivered', 'Sales A',
        18900.00, 945.00, 19845.00) RETURNING order_id INTO o8;
    INSERT INTO erp.order_items (order_id, line_number, product_id, quantity, unit_price) VALUES
        (o8, 1, p2, 300, 38.50), (o8, 2, p4, 200, 18.00);

    -- Order 9: Cancelled
    INSERT INTO erp.orders (order_number, customer_id, order_date, status, sales_rep,
        subtotal, tax_amount, total_amount)
    VALUES ('ORD-2025-0009', c4, '2025-11-01', 'cancelled', 'Sales B',
        9600.00, 480.00, 10080.00) RETURNING order_id INTO o9;
    INSERT INTO erp.order_items (order_id, line_number, product_id, quantity, unit_price) VALUES
        (o9, 1, p3, 30, 320.00);

    -- Order 10: Draft (current)
    INSERT INTO erp.orders (order_number, customer_id, order_date, status, sales_rep,
        subtotal, tax_amount, total_amount)
    VALUES ('ORD-2026-0001', c5, '2026-03-01', 'draft', 'Sales C',
        24640.00, 1232.00, 25872.00) RETURNING order_id INTO o10;
    INSERT INTO erp.order_items (order_id, line_number, product_id, quantity, unit_price) VALUES
        (o10, 1, p3, 50, 320.00), (o10, 2, p1, 300, 45.00), (o10, 3, p4, 80, 18.00);
END $$;
