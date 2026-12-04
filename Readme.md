# Olist E-Commerce Data Warehouse (ETL)

End-to-end ETL project on the Brazilian E-Commerce dataset by Olist.
Raw CSV files are loaded and transformed with **Pentaho Data Integration (PDI)** into a **PostgreSQL** star schema, then explored with **Apache Superset**.

## Architecture

```
Olist CSVs  ->  PDI (staging)  ->  PDI (dimensions + fact)  ->  PostgreSQL (dw)  ->  Apache Superset
```

## Tech stack

| Layer | Tool |
|-------|------|
| Extract / Load / Transform | Pentaho Data Integration 10 (Java 17) |
| Storage | PostgreSQL 16 (Docker) |
| Dashboards | Apache Superset (Docker) |
| Infra | Docker Compose, Linux Mint |

## Dataset

[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) (Kaggle), 9 CSV files:
orders, order_items, customers, products, sellers, order_payments, order_reviews, geolocation, product_category_name_translation.

## Data model (star schema)

- **Fact:** `fact_order_items` (grain: one order item), 112,650 rows
- **Dimensions:** `dim_date`, `dim_customer`, `dim_product`, `dim_seller`, `dim_payment`
- **Schemas:** `staging` (raw, all text) and `dw` (clean star schema)
- **Views for dashboards:** `dw.v_olist_sales` (fact joined with all dimensions) and `dw.v_repeat_buyers`

## Dashboard and business questions

All charts are built in Apache Superset on top of `dw.v_olist_sales`.

### Sales

**1. How does revenue evolve by month, and which months peak?**

![Revenue by month](documents/Revenue_by_month.png)

**2. What are the top 10 product categories by revenue?**

![Top 10 categories](documents/top_10_category.png)

**3. Which states and cities generate the most revenue and orders?**

![Revenue by state and city](documents/Revenue_by_state_and_city.png)

**4. What is the average order value, and how does it vary by state?**

![Average order value by state](documents/average_order_value.png)

### Delivery

**5. What is the average delivery time (purchase to delivered) by state?**

![Average delivery time by state](documents/Average_delivery_time_by_state.png)

**6. What percentage of orders are delivered late versus the estimated date?**

![Percentage of orders delivered late](documents/pct_orders_delivered_late.png)

**7. What is the average freight cost relative to the product price, by category or state?**

![Freight relative to price](documents/Freight_relative_to_price.png)

### Customers and reviews

**8. How does the review score relate to delivery delay?**

![Review score vs delivery delay](documents/Review_score_vs_delivery_delay.png)

**9. What share of customers are repeat buyers?**

![Repeat buyers](documents/Repeat_buyers.png)

### Sellers and payments

**10. Who are the top 10 sellers by revenue, and which payment types and installment counts are the most used?**

<!-- TODO: add the screenshots for Q10 (top sellers, payment types, installments) in documents/ and link them here -->

## Key findings

- Revenue grows steadily through 2017 and plateaus around 1M per month in 2018 (the last month is incomplete, hence the drop).
- São Paulo (SP) generates by far the most revenue of all states.
- About 6.8% of orders are delivered later than the estimated date.
- Delivery is fastest in SP and slowest in northern states such as AP and AM.
- Review scores fall sharply as delays grow: orders that arrive on time or early average above 4, while orders more than a week late average below 2.
- Only a small minority of customers buy more than once.

## Project structure

```
projet-ETL/
├── docker-compose.yml     # PostgreSQL + Superset
├── .env                   # not committed (see .env.example)
├── .env.example
├── data/                  # Olist CSV files (not committed)
├── sql/                   # 01_schema.sql (staging + dw), 02_views.sql (dashboard views)
├── pdi/                   # .ktr transformations and main_job.kjb
├── superset/              # Dockerfile and superset_config.py
├── documents/             # dashboard screenshots used in this README
└── Readme.md
```

## Getting started

### 1. Start PostgreSQL and Superset

```bash
docker compose up -d --build
docker compose ps        # postgres should show "healthy"
```

| Service | Access |
|---------|--------|
| PostgreSQL (from host) | localhost:5433, database `warehouse_db`, user `warehouse` |
| Superset | http://localhost:8088 (default login `admin` / `admin`) |

### 2. Create the schemas and views

```bash
docker exec -i projet_ETL psql -U warehouse -d warehouse_db < sql/01_schema.sql
```

### 3. Install Java 17 and PDI

```bash
sudo apt install openjdk-17-jdk
cd data-integration
chmod +x *.sh
./spoon.sh
```

Create a PostgreSQL connection named `olist_dw` (host `localhost`, port `5433`, database `warehouse_db`).

### 4. Run the ETL

Open `pdi/main_job.kjb` in Spoon and run it. Order of execution:
staging, truncate, dimensions, fact.

### 5. Create the dashboard views

```bash
docker exec -i projet_ETL psql -U warehouse -d warehouse_db < sql/02_views.sql
```

### 6. Build the dashboard in Superset

1. Settings, Database Connections, add PostgreSQL with the URI
   `postgresql+psycopg2://warehouse:warehouse_pass@postgres:5432/warehouse_db`
   (inside Docker the host is `postgres` and the port is `5432`).
2. Add `dw.v_olist_sales` and `dw.v_repeat_buyers` as datasets.
3. Create the charts and assemble the dashboard.

## Data quality checks

- Row counts: source vs. warehouse (fact = 112,650 = `staging.order_items`)
- No duplicate keys in dimensions
- No orphan foreign keys in the fact table (customer, product, seller)
- Null checks on key columns