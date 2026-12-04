-- Olist ETL: staging + star schema
-- Run: docker exec -i projet_ETL psql -U warehouse -d warehouse_db < sql/01_schema.sql

CREATE SCHEMA IF NOT EXISTS staging;
CREATE SCHEMA IF NOT EXISTS dw;

-- =====================================================
-- STAGING (raw CSV copies, everything as TEXT)
-- =====================================================

CREATE TABLE IF NOT EXISTS staging.customers (
    customer_id              TEXT,
    customer_unique_id       TEXT,
    customer_zip_code_prefix TEXT,
    customer_city            TEXT,
    customer_state           TEXT
);

CREATE TABLE IF NOT EXISTS staging.geolocation (
    geolocation_zip_code_prefix TEXT,
    geolocation_lat             TEXT,
    geolocation_lng             TEXT,
    geolocation_city            TEXT,
    geolocation_state           TEXT
);

CREATE TABLE IF NOT EXISTS staging.orders (
    order_id                      TEXT,
    customer_id                   TEXT,
    order_status                  TEXT,
    order_purchase_timestamp      TEXT,
    order_approved_at             TEXT,
    order_delivered_carrier_date  TEXT,
    order_delivered_customer_date TEXT,
    order_estimated_delivery_date TEXT
);

CREATE TABLE IF NOT EXISTS staging.order_items (
    order_id            TEXT,
    order_item_id       TEXT,
    product_id          TEXT,
    seller_id           TEXT,
    shipping_limit_date TEXT,
    price               TEXT,
    freight_value       TEXT
);

CREATE TABLE IF NOT EXISTS staging.order_payments (
    order_id             TEXT,
    payment_sequential   TEXT,
    payment_type         TEXT,
    payment_installments TEXT,
    payment_value        TEXT
);

CREATE TABLE IF NOT EXISTS staging.order_reviews (
    review_id               TEXT,
    order_id                TEXT,
    review_score            TEXT,
    review_comment_title    TEXT,
    review_comment_message  TEXT,
    review_creation_date    TEXT,
    review_answer_timestamp TEXT
);

-- note: "lenght" is the real (misspelled) column name in the Olist CSV
CREATE TABLE IF NOT EXISTS staging.products (
    product_id                 TEXT,
    product_category_name      TEXT,
    product_name_lenght        TEXT,
    product_description_lenght TEXT,
    product_photos_qty         TEXT,
    product_weight_g           TEXT,
    product_length_cm          TEXT,
    product_height_cm          TEXT,
    product_width_cm           TEXT
);

CREATE TABLE IF NOT EXISTS staging.sellers (
    seller_id              TEXT,
    seller_zip_code_prefix TEXT,
    seller_city            TEXT,
    seller_state           TEXT
);

CREATE TABLE IF NOT EXISTS staging.product_category_translation (
    product_category_name         TEXT,
    product_category_name_english TEXT
);

-- =====================================================
-- DATA WAREHOUSE (star schema)
-- =====================================================

CREATE TABLE IF NOT EXISTS dw.dim_date (
    date_key     INTEGER PRIMARY KEY,          -- YYYYMMDD
    full_date    DATE    NOT NULL UNIQUE,
    day          SMALLINT NOT NULL,
    month        SMALLINT NOT NULL,
    month_name   VARCHAR(15) NOT NULL,
    quarter      SMALLINT NOT NULL,
    year         SMALLINT NOT NULL,
    day_of_week  SMALLINT NOT NULL,            -- 1 = Monday
    day_name     VARCHAR(15) NOT NULL,
    is_weekend   BOOLEAN NOT NULL
);

CREATE TABLE IF NOT EXISTS dw.dim_customer (
    customer_key       INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_unique_id VARCHAR(50) NOT NULL UNIQUE,
    city               VARCHAR(100),
    state              CHAR(2),
    zip_prefix         VARCHAR(10)
);

CREATE TABLE IF NOT EXISTS dw.dim_product (
    product_key      INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_id       VARCHAR(50) NOT NULL UNIQUE,
    category         VARCHAR(100),
    category_english VARCHAR(100),
    weight_g         NUMERIC(10,2),
    length_cm        NUMERIC(8,2),
    height_cm        NUMERIC(8,2),
    width_cm         NUMERIC(8,2),
    photos_qty       SMALLINT
);

CREATE TABLE IF NOT EXISTS dw.dim_seller (
    seller_key INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    seller_id  VARCHAR(50) NOT NULL UNIQUE,
    city       VARCHAR(100),
    state      CHAR(2),
    zip_prefix VARCHAR(10)
);

CREATE TABLE IF NOT EXISTS dw.dim_payment (
    payment_key  INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    payment_type VARCHAR(30) NOT NULL,
    installments SMALLINT NOT NULL,
    UNIQUE (payment_type, installments)
);

CREATE TABLE IF NOT EXISTS dw.fact_order_items (
    order_id            VARCHAR(50) NOT NULL,
    order_item_id       SMALLINT    NOT NULL,
    customer_key        INTEGER NOT NULL REFERENCES dw.dim_customer (customer_key),
    product_key         INTEGER NOT NULL REFERENCES dw.dim_product (product_key),
    seller_key          INTEGER NOT NULL REFERENCES dw.dim_seller (seller_key),
    payment_key         INTEGER REFERENCES dw.dim_payment (payment_key),
    purchase_date_key   INTEGER NOT NULL REFERENCES dw.dim_date (date_key),
    delivered_date_key  INTEGER REFERENCES dw.dim_date (date_key),   -- NULL if not delivered
    estimated_date_key  INTEGER REFERENCES dw.dim_date (date_key),
    order_status        VARCHAR(20),
    price               NUMERIC(10,2) NOT NULL,
    freight_value       NUMERIC(10,2) NOT NULL,
    delivery_days       INTEGER,        -- delivered - purchase
    delay_days          INTEGER,        -- delivered - estimated (> 0 = late)
    is_late             BOOLEAN,
    review_score        SMALLINT,       -- order-level: average it, never sum it
    PRIMARY KEY (order_id, order_item_id)
);

-- indexes on foreign keys (speeds up Superset queries)
CREATE INDEX IF NOT EXISTS idx_fact_customer  ON dw.fact_order_items (customer_key);
CREATE INDEX IF NOT EXISTS idx_fact_product   ON dw.fact_order_items (product_key);
CREATE INDEX IF NOT EXISTS idx_fact_seller    ON dw.fact_order_items (seller_key);
CREATE INDEX IF NOT EXISTS idx_fact_purchase  ON dw.fact_order_items (purchase_date_key);