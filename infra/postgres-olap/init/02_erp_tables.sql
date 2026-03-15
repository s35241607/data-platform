-- ============================================================
-- PostgreSQL OLAP: ERP Tables (logical replication target)
-- v2: mirrors OLTP v2 schema including procurement module
-- NOTE: Generated columns must be plain columns on subscriber side.
--       ENUM types must be created independently.
-- ============================================================

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ─── ENUM types ───────────────────────────────────────────────
CREATE TYPE erp.supplier_tier  AS ENUM ('A', 'B', 'C', 'D');
CREATE TYPE erp.customer_tier  AS ENUM ('VIP', 'Gold', 'Silver', 'Bronze');
CREATE TYPE erp.order_status   AS ENUM ('draft', 'confirmed', 'processing', 'shipped', 'delivered', 'cancelled', 'returned');
CREATE TYPE erp.payment_status AS ENUM ('unpaid', 'partial', 'paid', 'overdue', 'voided');
CREATE TYPE erp.po_status      AS ENUM ('draft', 'sent', 'confirmed', 'partial_received', 'fully_received', 'closed', 'cancelled');
CREATE TYPE erp.gr_status      AS ENUM ('draft', 'confirmed', 'posted');

-- ─── Product Categories ──────────────────────────────────────
CREATE TABLE erp.product_categories (
    category_id     SERIAL PRIMARY KEY,
    category_code   VARCHAR(20)  NOT NULL UNIQUE,
    category_name   VARCHAR(100) NOT NULL,
    parent_id       INT REFERENCES erp.product_categories(category_id),
    is_active       BOOLEAN NOT NULL DEFAULT TRUE,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ─── Suppliers ───────────────────────────────────────────────
CREATE TABLE erp.suppliers (
    supplier_id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    supplier_code       VARCHAR(20)  NOT NULL UNIQUE,
    supplier_name       VARCHAR(200) NOT NULL,
    contact_name        VARCHAR(100),
    contact_email       VARCHAR(200),
    contact_phone       VARCHAR(50),
    country             VARCHAR(100) NOT NULL DEFAULT 'Taiwan',
    city                VARCHAR(100),
    address             TEXT,
    tax_id              VARCHAR(20),
    payment_term_days   INT NOT NULL DEFAULT 30,
    supplier_tier       erp.supplier_tier NOT NULL DEFAULT 'B',
    lead_time_days      INT NOT NULL DEFAULT 14,
    is_active           BOOLEAN NOT NULL DEFAULT TRUE,
    notes               TEXT,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ─── Customers ───────────────────────────────────────────────
CREATE TABLE erp.customers (
    customer_id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    customer_code       VARCHAR(20)  NOT NULL UNIQUE,
    company_name        VARCHAR(200) NOT NULL,
    contact_name        VARCHAR(100),
    contact_email       VARCHAR(200),
    contact_phone       VARCHAR(50),
    country             VARCHAR(100) NOT NULL DEFAULT 'Taiwan',
    region              VARCHAR(50),
    city                VARCHAR(100),
    address             TEXT,
    tax_id              VARCHAR(20),
    customer_tier       erp.customer_tier NOT NULL DEFAULT 'Bronze',
    credit_limit        NUMERIC(15, 2) NOT NULL DEFAULT 0,
    payment_term_days   INT NOT NULL DEFAULT 30,
    is_active           BOOLEAN NOT NULL DEFAULT TRUE,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ─── Products ────────────────────────────────────────────────
CREATE TABLE erp.products (
    product_id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    product_code        VARCHAR(50)  NOT NULL UNIQUE,
    product_name        VARCHAR(200) NOT NULL,
    category_id         INT REFERENCES erp.product_categories(category_id),
    primary_supplier_id UUID REFERENCES erp.suppliers(supplier_id),
    unit_of_measure     VARCHAR(20)  NOT NULL DEFAULT 'PCS',
    unit_price          NUMERIC(15, 4) NOT NULL DEFAULT 0,
    standard_cost       NUMERIC(15, 4),
    lead_time_days      INT NOT NULL DEFAULT 14,
    min_order_qty       NUMERIC(15, 4) NOT NULL DEFAULT 1,
    reorder_point       NUMERIC(15, 4) NOT NULL DEFAULT 0,
    reorder_qty         NUMERIC(15, 4) NOT NULL DEFAULT 0,
    is_active           BOOLEAN NOT NULL DEFAULT TRUE,
    description         TEXT,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ─── Warehouses ──────────────────────────────────────────────
CREATE TABLE erp.warehouses (
    warehouse_id        SERIAL PRIMARY KEY,
    warehouse_code      VARCHAR(20)  NOT NULL UNIQUE,
    warehouse_name      VARCHAR(100) NOT NULL,
    location            VARCHAR(200),
    is_active           BOOLEAN NOT NULL DEFAULT TRUE,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ─── Inventory ───────────────────────────────────────────────
-- NOTE: quantity_available is GENERATED on OLTP; plain column here
CREATE TABLE erp.inventory (
    inventory_id        SERIAL PRIMARY KEY,
    product_id          UUID NOT NULL REFERENCES erp.products(product_id),
    warehouse_id        INT  NOT NULL REFERENCES erp.warehouses(warehouse_id),
    quantity_on_hand    NUMERIC(15, 4) NOT NULL DEFAULT 0,
    quantity_reserved   NUMERIC(15, 4) NOT NULL DEFAULT 0,
    quantity_in_transit NUMERIC(15, 4) NOT NULL DEFAULT 0,
    quantity_available  NUMERIC(15, 4),   -- replicated from OLTP generated column
    last_updated_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (product_id, warehouse_id)
);

-- ─── Sales Orders ────────────────────────────────────────────
CREATE TABLE erp.orders (
    order_id            UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    order_number        VARCHAR(30)  NOT NULL UNIQUE,
    customer_id         UUID NOT NULL REFERENCES erp.customers(customer_id),
    order_date          DATE NOT NULL DEFAULT CURRENT_DATE,
    required_date       DATE,
    promised_date       DATE,
    shipped_date        DATE,
    delivered_date      DATE,
    status              erp.order_status NOT NULL DEFAULT 'draft',
    payment_status      erp.payment_status NOT NULL DEFAULT 'unpaid',
    payment_due_date    DATE,
    sales_rep           VARCHAR(100),
    sales_channel       VARCHAR(50),
    delivery_term       VARCHAR(50),
    shipping_method     VARCHAR(50),
    shipping_address    TEXT,
    currency            VARCHAR(3)   NOT NULL DEFAULT 'TWD',
    exchange_rate       NUMERIC(10, 6) NOT NULL DEFAULT 1,
    subtotal            NUMERIC(15, 2) NOT NULL DEFAULT 0,
    discount_amount     NUMERIC(15, 2) NOT NULL DEFAULT 0,
    tax_amount          NUMERIC(15, 2) NOT NULL DEFAULT 0,
    shipping_amount     NUMERIC(15, 2) NOT NULL DEFAULT 0,
    total_amount        NUMERIC(15, 2) NOT NULL DEFAULT 0,
    notes               TEXT,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ─── Order Items ─────────────────────────────────────────────
-- NOTE: line_amount is GENERATED on OLTP; plain column here
CREATE TABLE erp.order_items (
    order_item_id       UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    order_id            UUID NOT NULL REFERENCES erp.orders(order_id) ON DELETE CASCADE,
    line_number         INT  NOT NULL,
    product_id          UUID NOT NULL REFERENCES erp.products(product_id),
    quantity            NUMERIC(15, 4) NOT NULL,
    unit_price          NUMERIC(15, 4) NOT NULL,
    standard_cost       NUMERIC(15, 4),
    discount_pct        NUMERIC(5, 4) NOT NULL DEFAULT 0,
    line_amount         NUMERIC(15, 2),   -- replicated from OLTP generated column
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (order_id, line_number)
);

-- ─── Purchase Orders ─────────────────────────────────────────
CREATE TABLE erp.purchase_orders (
    po_id               UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    po_number           VARCHAR(30)  NOT NULL UNIQUE,
    supplier_id         UUID NOT NULL REFERENCES erp.suppliers(supplier_id),
    buyer               VARCHAR(100),
    order_date          DATE NOT NULL DEFAULT CURRENT_DATE,
    expected_date       DATE,
    actual_date         DATE,
    status              erp.po_status NOT NULL DEFAULT 'draft',
    currency            VARCHAR(3)   NOT NULL DEFAULT 'TWD',
    exchange_rate       NUMERIC(10, 6) NOT NULL DEFAULT 1,
    payment_term_days   INT NOT NULL DEFAULT 30,
    subtotal            NUMERIC(15, 2) NOT NULL DEFAULT 0,
    tax_amount          NUMERIC(15, 2) NOT NULL DEFAULT 0,
    total_amount        NUMERIC(15, 2) NOT NULL DEFAULT 0,
    notes               TEXT,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ─── Purchase Order Items ─────────────────────────────────────
-- NOTE: line_amount is GENERATED on OLTP; plain column here
CREATE TABLE erp.purchase_order_items (
    po_item_id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    po_id               UUID NOT NULL REFERENCES erp.purchase_orders(po_id) ON DELETE CASCADE,
    line_number         INT  NOT NULL,
    product_id          UUID NOT NULL REFERENCES erp.products(product_id),
    quantity_ordered    NUMERIC(15, 4) NOT NULL,
    quantity_received   NUMERIC(15, 4) NOT NULL DEFAULT 0,
    unit_cost           NUMERIC(15, 4) NOT NULL,
    line_amount         NUMERIC(15, 2),   -- replicated from OLTP generated column
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (po_id, line_number)
);

-- ─── Goods Receipts ──────────────────────────────────────────
CREATE TABLE erp.goods_receipts (
    gr_id               UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    gr_number           VARCHAR(30)  NOT NULL UNIQUE,
    po_id               UUID NOT NULL REFERENCES erp.purchase_orders(po_id),
    warehouse_id        INT  NOT NULL REFERENCES erp.warehouses(warehouse_id),
    receipt_date        DATE NOT NULL DEFAULT CURRENT_DATE,
    status              erp.gr_status NOT NULL DEFAULT 'draft',
    received_by         VARCHAR(100),
    notes               TEXT,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ─── Goods Receipt Items ──────────────────────────────────────
CREATE TABLE erp.goods_receipt_items (
    gr_item_id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    gr_id               UUID NOT NULL REFERENCES erp.goods_receipts(gr_id) ON DELETE CASCADE,
    po_item_id          UUID NOT NULL REFERENCES erp.purchase_order_items(po_item_id),
    line_number         INT  NOT NULL,
    product_id          UUID NOT NULL REFERENCES erp.products(product_id),
    quantity_received   NUMERIC(15, 4) NOT NULL,
    quantity_accepted   NUMERIC(15, 4) NOT NULL,
    quantity_rejected   NUMERIC(15, 4) NOT NULL DEFAULT 0,
    unit_cost           NUMERIC(15, 4) NOT NULL,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (gr_id, line_number)
);
