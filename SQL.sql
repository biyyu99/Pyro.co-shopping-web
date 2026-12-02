-- =====================================================================
-- DATABASE: DB_pyro (PostgreSQL)
-- PYRO.CO ONLINE STORE SYSTEM
-- =====================================================================

-- 1. EXTENSION
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- 2. ENUM TYPES
CREATE TYPE user_role      AS ENUM ('admin', 'buyer');
CREATE TYPE order_status   AS ENUM ('pending_payment', 'paid', 'shipped', 'completed', 'cancelled');
CREATE TYPE payment_status AS ENUM ('pending', 'success', 'failed', 'expired');
CREATE TYPE payment_method AS ENUM ('bank_transfer', 'ewallet', 'credit_card', 'cod');

-- 3. ORDER CODE SEQUENCE
CREATE SEQUENCE IF NOT EXISTS order_code_seq START 1;

-- =====================================================================
-- 4. CORE TABLES
-- =====================================================================

-- Users (Admin & Buyer)
CREATE TABLE users (
    id            BIGSERIAL    PRIMARY KEY,
    name          VARCHAR(100) NOT NULL,
    email         VARCHAR(150) NOT NULL UNIQUE,
    password_hash TEXT         NOT NULL,
    phone         VARCHAR(20),
    role          user_role    NOT NULL DEFAULT 'buyer',
    is_active     BOOLEAN      NOT NULL DEFAULT TRUE,
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at    TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- Shipping Addresses
CREATE TABLE addresses (
    id             BIGSERIAL    PRIMARY KEY,
    user_id        BIGINT       NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    label          VARCHAR(50)  NOT NULL DEFAULT 'Home',
    recipient_name VARCHAR(100) NOT NULL,
    phone          VARCHAR(20)  NOT NULL,
    full_address   TEXT         NOT NULL,
    city           VARCHAR(100) NOT NULL,
    province       VARCHAR(100) NOT NULL,
    postal_code    VARCHAR(10),
    is_default     BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at     TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- Product Categories
CREATE TABLE categories (
    id          BIGSERIAL    PRIMARY KEY,
    name        VARCHAR(100) NOT NULL UNIQUE,
    slug        VARCHAR(120) NOT NULL UNIQUE,
    description TEXT,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- Products
CREATE TABLE products (
    id          BIGSERIAL     PRIMARY KEY,
    category_id BIGINT        NOT NULL REFERENCES categories(id) ON DELETE RESTRICT,
    name        VARCHAR(150)  NOT NULL,
    slug        VARCHAR(170)  NOT NULL UNIQUE,
    description TEXT,
    price       NUMERIC(12,2) NOT NULL CHECK (price >= 0),
    image_url   TEXT,
    is_active   BOOLEAN       NOT NULL DEFAULT TRUE,
    created_at  TIMESTAMPTZ   NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ   NOT NULL DEFAULT NOW()
);

-- Product Variants (Size, Color, Stock)
CREATE TABLE product_variants (
    id         BIGSERIAL   PRIMARY KEY,
    product_id BIGINT      NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    sku        VARCHAR(50) NOT NULL UNIQUE,
    size       VARCHAR(10) NOT NULL,
    color      VARCHAR(50) NOT NULL,
    stock      INTEGER     NOT NULL DEFAULT 0 CHECK (stock >= 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (product_id, size, color)
);

-- Shopping Carts & Cart Items
CREATE TABLE carts (
    id         BIGSERIAL   PRIMARY KEY,
    user_id    BIGINT      NOT NULL UNIQUE REFERENCES users(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE cart_items (
    id         BIGSERIAL PRIMARY KEY,
    cart_id    BIGINT    NOT NULL REFERENCES carts(id) ON DELETE CASCADE,
    variant_id BIGINT    NOT NULL REFERENCES product_variants(id) ON DELETE CASCADE,
    quantity   INTEGER   NOT NULL DEFAULT 1 CHECK (quantity > 0),
    UNIQUE (cart_id, variant_id)
);

-- Wishlists
CREATE TABLE wishlists (
    user_id    BIGINT      NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    product_id BIGINT      NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (user_id, product_id)
);

-- Orders & Order Items
CREATE TABLE orders (
    id               BIGSERIAL     PRIMARY KEY,
    order_code       VARCHAR(30)   NOT NULL UNIQUE,
    user_id          BIGINT        NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    recipient_name   VARCHAR(100)  NOT NULL,
    phone            VARCHAR(20)   NOT NULL,
    shipping_address TEXT          NOT NULL,
    subtotal         NUMERIC(12,2) NOT NULL CHECK (subtotal >= 0),
    shipping_cost    NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (shipping_cost >= 0),
    total            NUMERIC(12,2) NOT NULL CHECK (total >= 0),
    status           order_status  NOT NULL DEFAULT 'pending_payment',
    tracking_number  VARCHAR(50),
    notes            TEXT,
    created_at       TIMESTAMPTZ   NOT NULL DEFAULT NOW(),
    updated_at       TIMESTAMPTZ   NOT NULL DEFAULT NOW()
);

CREATE TABLE order_items (
    id           BIGSERIAL     PRIMARY KEY,
    order_id     BIGINT        NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
    variant_id   BIGINT        NOT NULL REFERENCES product_variants(id) ON DELETE RESTRICT,
    product_name VARCHAR(150)  NOT NULL,
    size         VARCHAR(10)   NOT NULL,
    color        VARCHAR(50)   NOT NULL,
    unit_price   NUMERIC(12,2) NOT NULL CHECK (unit_price >= 0),
    quantity     INTEGER       NOT NULL CHECK (quantity > 0),
    subtotal     NUMERIC(12,2) GENERATED ALWAYS AS (unit_price * quantity) STORED
);

-- Payments
CREATE TABLE payments (
    id         BIGSERIAL      PRIMARY KEY,
    order_id   BIGINT         NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
    method     payment_method NOT NULL,
    amount     NUMERIC(12,2)  NOT NULL CHECK (amount >= 0),
    status     payment_status NOT NULL DEFAULT 'pending',
    proof_url  TEXT,
    paid_at    TIMESTAMPTZ,
    created_at TIMESTAMPTZ    NOT NULL DEFAULT NOW()
);

-- Product Reviews
CREATE TABLE reviews (
    id         BIGSERIAL   PRIMARY KEY,
    user_id    BIGINT      NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    product_id BIGINT      NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    order_id   BIGINT      NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
    rating     SMALLINT    NOT NULL CHECK (rating BETWEEN 1 AND 5),
    comment    TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (user_id, product_id, order_id)
);

-- =====================================================================
-- 5. INDEXES
-- =====================================================================
CREATE INDEX idx_products_category ON products(category_id);
CREATE INDEX idx_products_active   ON products(is_active);
CREATE INDEX idx_variants_product  ON product_variants(product_id);
CREATE INDEX idx_orders_user       ON orders(user_id);
CREATE INDEX idx_orders_status     ON orders(status);
CREATE INDEX idx_order_items_order ON order_items(order_id);
CREATE INDEX idx_payments_order    ON payments(order_id);

-- =====================================================================
-- 6. AUTOMATIC TRIGGERS
-- =====================================================================

-- Auto-update updated_at timestamp
CREATE OR REPLACE FUNCTION set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_users_updated    BEFORE UPDATE ON users            FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER trg_products_updated BEFORE UPDATE ON products         FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER trg_variants_updated BEFORE UPDATE ON product_variants FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER trg_carts_updated    BEFORE UPDATE ON carts            FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER trg_orders_updated   BEFORE UPDATE ON orders           FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- Auto-create shopping cart when a new buyer registers
CREATE OR REPLACE FUNCTION create_cart_for_new_user()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.role = 'buyer' THEN
        INSERT INTO carts (user_id) VALUES (NEW.id);
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_create_cart
    AFTER INSERT ON users
    FOR EACH ROW EXECUTE FUNCTION create_cart_for_new_user();

-- =====================================================================
-- 7. STORED PROCEDURES (ATOMIC TRANSACTIONS)
-- =====================================================================

-- Checkout: Cart -> Order -> Payment -> Deduct Stock
CREATE OR REPLACE FUNCTION checkout(
    p_user_id       BIGINT,
    p_address_id    BIGINT,
    p_method        payment_method,
    p_shipping_cost NUMERIC DEFAULT 0
) RETURNS BIGINT AS $$
DECLARE
    v_cart_id  BIGINT;
    v_order_id BIGINT;
    v_addr     addresses%ROWTYPE;
    v_subtotal NUMERIC(12,2);
    v_item     RECORD;
BEGIN
    SELECT id INTO v_cart_id FROM carts WHERE user_id = p_user_id;
    IF v_cart_id IS NULL THEN
        RAISE EXCEPTION 'Cart not found';
    END IF;

    SELECT * INTO v_addr FROM addresses WHERE id = p_address_id AND user_id = p_user_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Invalid shipping address';
    END IF;

    SELECT COALESCE(SUM(p.price * ci.quantity), 0) INTO v_subtotal
    FROM cart_items ci
    JOIN product_variants pv ON pv.id = ci.variant_id
    JOIN products p          ON p.id  = pv.product_id
    WHERE ci.cart_id = v_cart_id;

    IF v_subtotal = 0 THEN
        RAISE EXCEPTION 'Shopping cart is empty';
    END IF;

    INSERT INTO orders (
        order_code, user_id, recipient_name, phone, shipping_address,
        subtotal, shipping_cost, total
    )
    VALUES (
        'INV-' || TO_CHAR(NOW(), 'YYYYMMDD') || '-' || LPAD(NEXTVAL('order_code_seq')::TEXT, 5, '0'),
        p_user_id,
        v_addr.recipient_name,
        v_addr.phone,
        v_addr.full_address || ', ' || v_addr.city || ', ' || v_addr.province || COALESCE(' ' || v_addr.postal_code, ''),
        v_subtotal,
        p_shipping_cost,
        v_subtotal + p_shipping_cost
    )
    RETURNING id INTO v_order_id;

    FOR v_item IN
        SELECT ci.variant_id, ci.quantity, p.name, p.price, pv.size, pv.color, pv.stock
        FROM cart_items ci
        JOIN product_variants pv ON pv.id = ci.variant_id
        JOIN products p          ON p.id  = pv.product_id
        WHERE ci.cart_id = v_cart_id
        FOR UPDATE OF pv
    LOOP
        IF v_item.stock < v_item.quantity THEN
            RAISE EXCEPTION 'Insufficient stock for % (% / %)', v_item.name, v_item.size, v_item.color;
        END IF;

        INSERT INTO order_items (order_id, variant_id, product_name, size, color, unit_price, quantity)
        VALUES (v_order_id, v_item.variant_id, v_item.name, v_item.size, v_item.color, v_item.price, v_item.quantity);

        UPDATE product_variants SET stock = stock - v_item.quantity WHERE id = v_item.variant_id;
    END LOOP;

    INSERT INTO payments (order_id, method, amount)
    VALUES (v_order_id, p_method, v_subtotal + p_shipping_cost);

    DELETE FROM cart_items WHERE cart_id = v_cart_id;

    RETURN v_order_id;
END;
$$ LANGUAGE plpgsql;

-- Cancel Order & Restore Stock
CREATE OR REPLACE FUNCTION cancel_order(p_order_id BIGINT)
RETURNS VOID AS $$
DECLARE
    v_status order_status;
BEGIN
    SELECT status INTO v_status FROM orders WHERE id = p_order_id FOR UPDATE;

    IF v_status NOT IN ('pending_payment', 'paid') THEN
        RAISE EXCEPTION 'Order cannot be cancelled (current status: %)', v_status;
    END IF;

    UPDATE product_variants pv
    SET stock = pv.stock + oi.quantity
    FROM order_items oi
    WHERE oi.order_id = p_order_id AND oi.variant_id = pv.id;

    UPDATE orders   SET status = 'cancelled' WHERE id = p_order_id;
    UPDATE payments SET status = 'failed'    WHERE order_id = p_order_id AND status = 'pending';
END;
$$ LANGUAGE plpgsql;

-- =====================================================================
-- 8. VIEWS (Used by Backend for Clean Queries without Manual JOINs)
-- =====================================================================

DROP VIEW IF EXISTS v_product_catalog CASCADE;
DROP VIEW IF EXISTS v_cart_detail CASCADE;
DROP VIEW IF EXISTS v_order_detail CASCADE;
DROP VIEW IF EXISTS v_admin_summary CASCADE;
DROP VIEW IF EXISTS v_admin_orders CASCADE;
DROP VIEW IF EXISTS v_admin_product_stock CASCADE;
DROP VIEW IF EXISTS v_low_stock_products CASCADE;

-- Full Product Catalog (with total stock, category, and size variants)
CREATE OR REPLACE VIEW v_product_catalog AS
SELECT
    p.id,
    p.name,
    p.slug,
    p.description,
    p.price,
    p.image_url,
    p.is_active,
    p.created_at,
    c.id   AS category_id,
    c.name AS category_name,
    COALESCE(SUM(pv.stock), 0)::int AS total_stock,
    COALESCE(
        json_agg(
            json_build_object(
                'variant_id', pv.id,
                'size', pv.size,
                'color', pv.color,
                'stock', pv.stock
            ) ORDER BY pv.id
        ) FILTER (WHERE pv.id IS NOT NULL),
        '[]'::json
    ) AS size_variants
FROM products p
JOIN categories c             ON c.id = p.category_id
LEFT JOIN product_variants pv ON pv.product_id = p.id
GROUP BY p.id, c.id, c.name;

-- Shopping Cart Details
CREATE OR REPLACE VIEW v_cart_detail AS
SELECT
    c.user_id,
    ci.id                                 AS cart_item_id,
    ci.variant_id,
    pv.product_id,
    p.name                                AS product_name,
    pv.size,
    pv.color,
    pv.stock,
    p.price,
    ci.quantity,
    (p.price * ci.quantity)::numeric(12,2) AS subtotal,
    p.image_url
FROM carts c
JOIN cart_items ci       ON ci.cart_id = c.id
JOIN product_variants pv ON pv.id      = ci.variant_id
JOIN products p          ON p.id       = pv.product_id;

-- Full Order Details + Order Items
CREATE OR REPLACE VIEW v_order_detail AS
SELECT
    o.id           AS order_id,
    o.order_code,
    o.user_id,
    o.recipient_name,
    o.phone,
    o.shipping_address,
    o.subtotal,
    o.shipping_cost,
    o.total,
    o.status,
    o.tracking_number,
    o.notes,
    o.created_at,
    u.name         AS buyer_name,
    u.email        AS buyer_email,
    u.phone        AS buyer_phone,
    p.method       AS payment_method,
    p.status       AS payment_status,
    p.proof_url,
    oi.id          AS item_id,
    oi.variant_id,
    pv.product_id,
    oi.product_name,
    oi.size,
    oi.color,
    oi.unit_price,
    oi.quantity,
    oi.subtotal    AS item_subtotal,
    pr.image_url
FROM orders o
JOIN users u                  ON u.id        = o.user_id
LEFT JOIN payments p          ON p.order_id  = o.id
LEFT JOIN order_items oi      ON oi.order_id = o.id
LEFT JOIN product_variants pv ON pv.id       = oi.variant_id
LEFT JOIN products pr         ON pr.id       = pv.product_id;

-- Admin Dashboard Summary
CREATE OR REPLACE VIEW v_admin_summary AS
SELECT
    (SELECT COUNT(*) FROM orders WHERE status = 'paid') AS paid_orders,
    (SELECT COALESCE(SUM(oi.quantity), 0)
     FROM order_items oi
     JOIN orders o ON o.id = oi.order_id
     WHERE o.status IN ('paid', 'shipped', 'completed')) AS total_items_sold,
    (SELECT COALESCE(SUM(stock), 0) FROM product_variants) AS total_product_stock;

-- Admin Orders List
CREATE OR REPLACE VIEW v_admin_orders AS
SELECT
    o.id,
    o.order_code,
    u.name    AS buyer_name,
    o.total,
    o.status,
    py.status AS payment_status,
    o.tracking_number,
    o.created_at
FROM orders o
JOIN users u          ON u.id = o.user_id
LEFT JOIN payments py ON py.order_id = o.id
ORDER BY o.created_at DESC;

-- Admin Product Stock
CREATE OR REPLACE VIEW v_admin_product_stock AS
SELECT
    p.id,
    p.name AS product_name,
    c.name AS category_name,
    COALESCE(SUM(pv.stock), 0)::int AS total_stock
FROM products p
JOIN categories c             ON c.id = p.category_id
LEFT JOIN product_variants pv ON pv.product_id = p.id
WHERE p.is_active
GROUP BY p.id, p.name, c.name
ORDER BY p.id;

-- Low Stock Warning (Stock <= 5)
CREATE OR REPLACE VIEW v_low_stock_products AS
SELECT
    p.id,
    p.name AS product_name,
    c.name AS category_name,
    COALESCE(SUM(pv.stock), 0)::int AS total_stock,
    CASE
        WHEN COALESCE(SUM(pv.stock), 0) = 0 THEN 'OUT OF STOCK'
        ELSE 'LOW STOCK'
    END AS stock_warning
FROM products p
JOIN categories c             ON c.id = p.category_id
LEFT JOIN product_variants pv ON pv.product_id = p.id
WHERE p.is_active
GROUP BY p.id, p.name, c.name
HAVING COALESCE(SUM(pv.stock), 0) <= 5
ORDER BY total_stock ASC;

-- =====================================================================
-- 9. CHECK QUERIES (RUN MANUALLY AS NEEDED)
-- =====================================================================

-- 1) CHECK PRODUCTS & SIZE VARIANTS:
-- SELECT * FROM v_product_catalog;
-- SELECT p.id, p.name, pv.size, pv.color, pv.stock, p.price
-- FROM products p
-- LEFT JOIN product_variants pv ON pv.product_id = p.id
-- ORDER BY p.id ASC;

-- 2) CHECK LOW STOCK WARNINGS:
-- SELECT * FROM v_low_stock_products;

-- 3) CHECK CATEGORIES:
-- SELECT id, name, slug, description FROM categories;

-- 4) CHECK USERS:
-- SELECT id, name, email, phone, role, is_active FROM users;

-- 5) CHECK SHOPPING CART (Replace user_id):
-- SELECT * FROM v_cart_detail WHERE user_id = 1;

-- =====================================================================
-- 10. DEFAULT CATEGORIES SEED (ENGLISH)
-- =====================================================================
INSERT INTO categories (name, slug, description) VALUES
('T-Shirts', 't-shirts', 'Casual tops'),
('Shoes', 'shoes', 'Everyday footwear'),
('Accessories', 'accessories', 'Fashion essentials'),
('Pants', 'pants', 'Bottoms & denim')
ON CONFLICT (slug) DO NOTHING;


-- 6) CHECK ORDERS & DETAILS:
-- SELECT * FROM v_admin_orders;
-- SELECT * FROM v_order_detail WHERE order_id = 1;

-- 7) CHECK ADMIN SUMMARY:
-- SELECT * FROM v_admin_summary;
