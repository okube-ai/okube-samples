-- Demo tables, copied (CTAS) from the `samples` catalog available in every workspace.
-- Catalog `rbac_abac_demo` is hard-coded: change it here too if you change `catalog` in stack.yaml.
USE CATALOG rbac_abac_demo;

CREATE OR REPLACE TABLE sales.transactions AS SELECT * FROM samples.bakehouse.sales_transactions;
CREATE OR REPLACE TABLE sales.franchises   AS SELECT * FROM samples.bakehouse.sales_franchises;

CREATE OR REPLACE TABLE customers.customers AS SELECT * FROM samples.bakehouse.sales_customers;
CREATE OR REPLACE TABLE customers.reviews   AS SELECT * FROM samples.bakehouse.media_customer_reviews;

CREATE OR REPLACE TABLE hr_benefits.claims AS SELECT * FROM samples.healthverity.claims_sample_synthetic;

CREATE OR REPLACE TABLE finance.orders   AS SELECT * FROM samples.tpch.orders;
CREATE OR REPLACE TABLE finance.lineitem AS SELECT * FROM samples.tpch.lineitem;
CREATE OR REPLACE TABLE finance.customer AS SELECT * FROM samples.tpch.customer;
