-- Views used by Superset

CREATE OR REPLACE VIEW dw.v_olist_sales AS
SELECT f.order_id, f.order_item_id, f.order_status,
       f.price, f.freight_value, f.delivery_days, f.delay_days,
       f.is_late, f.review_score,
       d.full_date AS purchase_date, d.year, d.month_name,
       c.customer_unique_id, c.state AS customer_state, c.city AS customer_city,
       p.category_english,
       s.seller_id, s.state AS seller_state,
       pay.payment_type, pay.installments
FROM dw.fact_order_items f
JOIN dw.dim_date d      ON d.date_key = f.purchase_date_key
JOIN dw.dim_customer c  ON c.customer_key = f.customer_key
JOIN dw.dim_product p   ON p.product_key = f.product_key
JOIN dw.dim_seller s    ON s.seller_key = f.seller_key
LEFT JOIN dw.dim_payment pay ON pay.payment_key = f.payment_key;

CREATE OR REPLACE VIEW dw.v_repeat_buyers AS
SELECT CASE WHEN n > 1 THEN 'repeat' ELSE 'one-time' END AS buyer_type,
       count(*) AS customers
FROM (SELECT c.customer_unique_id, count(DISTINCT f.order_id) AS n
      FROM dw.fact_order_items f
      JOIN dw.dim_customer c ON c.customer_key = f.customer_key
      GROUP BY 1) t
GROUP BY 1;