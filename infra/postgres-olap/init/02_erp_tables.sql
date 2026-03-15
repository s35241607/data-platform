-- ============================================================
-- PostgreSQL OLAP: ERP Tables (logical replication target)
-- Must mirror the structure of OLTP erp.* tables.
-- NOTE: Generated columns and ENUM types need special handling.
-- ============================================================

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ─── ENUM type (must exist before orders table) ──────────────
CREATE TYPE erp.order_status AS ENUM (
    'draft', 'confirmed', 'processing', 'shipped', 'delivered', 'cancelled', 'returned'
);

-- ─── Customers ───────────────────────────────────────────────
CREATE TABLE erp.customers (
    customer_id     UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    customer_code   VARCHAR(20) NOT NULL UNIQUE,
    company_name    VARCHAR(200) NOT NULL,
    contact_name    VARCHAR(100),
    contact_email   VARCHAR(200),
    contact_phone   VARCHAR(50),
    country         VARCHAR(100) NOT NULL DEFAULT 'Taiwan',
    city            VARCHAR(100),
    address         TEXT,
    tax_id          VARCHAR(20),
    credit_limit    NUMERIC(15, 2) DEFAULT 0,
    is_active       BOOLEAN NOT NULL DEFAULT TRUE,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ─── Product Categories ──────────────────────────────────────
CREATE TABLE erp.product_categories (
    category_id     SERIAL PRIMARY KEY,
    category_code   VARCHAR(20) NOT NULL UNIQUE,
    category_name   VARCHAR(100) NOT NULL,
    parent_id       INT REFERENCES erp.product_categories(category_id),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ─── Products ────────────────────────────────────────────────
CREATE TABLE erp.products (
    product_id      UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    product_code    VARCHAR(50) NOT NULL UNIQUE,
    product_name    VARCHAR(200) NOT NULL,
    category_id     INT REFERENCES erp.product_categories(category_id),
    unit_of_measure VARCHAR(20) NOT NULL DEFAULT 'EA',
    unit_price      NUMERIC(15, 4) NOT NULL DEFAULT 0,
    cost_price      NUMERIC(15, 4),
    is_active       BOOLEAN NOT NULL DEFAULT TRUE,
    description     TEXT,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ─── Inventory ───────────────────────────────────────────────
-- NOTE: GENERATED ALWAYS columns cannot be replicated; omit the generated column
--       and recreate the logic as a plain numeric column on the subscriber side.
CREATE TABLE erp.inventory (
    inventory_id        SERIAL PRIMARY KEY,
    product_id          UUID NOT NULL REFERENCES erp.products(product_id),
    warehouse_code      VARCHAR(20) NOT NULL DEFAULT 'WH-001',
    quantity_on_hand    NUMERIC(15, 4) NOT NULL DEFAULT 0,
    quantity_reserved   NUMERIC(15, 4) NOT NULL DEFAULT 0,
    quantity_available  NUMERIC(15, 4),  -- populated via replication (not generated)
    last_updated_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (product_id, warehouse_code)
);

-- ─── Orders ──────────────────────────────────────────────────
CREATE TABLE erp.orders (
    order_id        UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    order_number    VARCHAR(30) NOT NULL UNIQUE,
    customer_id     UUID NOT NULL REFERENCES erp.customers(customer_id),
    order_date      DATE NOT NULL DEFAULT CURRENT_DATE,
    required_date   DATE,
    shipped_date    DATE,
    status          erp.order_status NOT NULL DEFAULT 'draft',
    sales_rep       VARCHAR(100),
    shipping_method VARCHAR(50),
    shipping_address TEXT,
    currency        VARCHAR(3) NOT NULL DEFAULT 'TWD',
    exchange_rate   NUMERIC(10, 6) NOT NULL DEFAULT 1,
    subtotal        NUMERIC(15, 2) NOT NULL DEFAULT 0,
    discount_amount NUMERIC(15, 2) NOT NULL DEFAULT 0,
    tax_amount      NUMERIC(15, 2) NOT NULL DEFAULT 0,
    shipping_amount NUMERIC(15, 2) NOT NULL DEFAULT 0,
    total_amount    NUMERIC(15, 2) NOT NULL DEFAULT 0,
    notes           TEXT,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ─── Order Items ─────────────────────────────────────────────
-- NOTE: GENERATED ALWAYS column (line_total) must be a plain column on subscriber.
CREATE TABLE erp.order_items (
    order_item_id   UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    order_id        UUID NOT NULL REFERENCES erp.orders(order_id) ON DELETE CASCADE,
    line_number     INT NOT NULL,
    product_id      UUID NOT NULL REFERENCES erp.products(product_id),
    quantity        NUMERIC(15, 4) NOT NULL,
    unit_price      NUMERIC(15, 4) NOT NULL,
    discount_pct    NUMERIC(5, 4) NOT NULL DEFAULT 0,
    line_total      NUMERIC(15, 2),  -- populated via replication (not generated)
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (order_id, line_number)
);
