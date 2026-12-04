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
| Extract / Load / Transform | Pentaho Data Integration 10.0.0 (Java 17) |
| Storage | PostgreSQL 16 (Docker) |
| Dashboards | Apache Superset (Docker) |
| Infra | Docker Compose, Linux Mint |

## Dataset

[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) (Kaggle), 9 CSV files:
orders, order_items, customers, products, sellers, order_payments, order_reviews, geolocation, product_category_name_translation.

## Business questions

### Sales
1. How does revenue evolve by month, and which months peak?
2. What are the top 10 product categories by revenue?
3. Which states and cities generate the most revenue and orders?
4. What is the average order value, and how does it vary by state?

### Delivery
5. What is the average delivery time (purchase to delivered) by state?
6. What percentage of orders are delivered late versus the estimated date?
7. What is the average freight cost relative to the product price, by category or state?

### Customers and reviews
8. How does the review score relate to delivery delay?
9. What share of customers are repeat buyers?

### Sellers and payments
10. Who are the top 10 sellers by revenue, and which payment types and installment counts are the most used?

## Data model (star schema)

- **Fact:** `fact_order_items` (grain: one order item)
- **Dimensions:** `dim_date`, `dim_customer`, `dim_product`, `dim_seller`, `dim_payment`
- **Schemas:** `staging` (raw, all text) and `dw` (clean star schema)

## Project structure

```
projet-ETL/
├── docker-compose.yml
├── .env               # not committed
├── data/              # Olist CSV files (not committed)
├── sql/               # DDL for staging and dw schemas
├── pdi/               # .ktr transformations and .kjb jobs
└── README.md
```

## Getting started

### 1. Start PostgreSQL

```bash
docker compose up -d
docker compose ps        # should show "healthy"
```

PostgreSQL is exposed on host port **5433** (container port 5432).

| Setting | Value |
|---------|-------|
| Host | localhost |
| Port | 5433 |
| Database | warehouse_db |
| User | warehouse |

### 2. Install Java 17 and PDI

```bash
sudo apt install openjdk-17-jdk
cd data-integration
chmod +x *.sh
./spoon.sh
```

### 3. Create the schemas

Run the scripts in `sql/` to create the `staging` and `dw` schemas and tables.

### 4. Run the ETL

Open the main job in `pdi/` with Spoon and run it. Order of execution:
staging, dimensions, fact.

### 5. Dashboards

Start Superset, connect it to the `dw` schema of PostgreSQL, create datasets, and build the dashboard.

## Data quality checks

- Row counts: source vs. warehouse
- No duplicate keys in dimensions
- No orphan foreign keys in the fact table
- Null checks on key columns