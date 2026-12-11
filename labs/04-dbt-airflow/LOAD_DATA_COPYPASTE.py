# Load Sales Lakehouse - Copy-Paste Version
# Run this cell-by-cell in a Fabric notebook

# Cell 1: Configuration
%%configure -f
{
  "conf": {
    "spark.microsoft.delta.optimizeWrite.enabled":"true",
    "spark.microsoft.delta.autoCompact.enabled":"true"
  },
  "args": ["--package", "io.delta:delta-core_2.12:3.0.0", "--conf", "spark.sql.extensions=io.delta.sql.DeltaSparkSessionExtension"]
}

# Cell 2: Get context
context = notebookutils.runtime.context
db = context.notebookutils.lakehouse.get_default_lakehouse()

# Cell 3: Create schema
%%sql
CREATE SCHEMA IF NOT EXISTS seed;

# Cell 4: Create customers table
%%sql
CREATE OR REPLACE TABLE seed.customers (
    customer_id INT GENERATED ALWAYS AS IDENTITY (START WITH 1 INCREMENT BY 1),
    customer_name VARCHAR(100),
    segment VARCHAR(20),
    country VARCHAR(50)
)
USING DELTA;

# Cell 5: Load customers
%%sql
INSERT INTO seed.customers (customer_name, segment, country)
SELECT * FROM VALUES
    ('Alpine Ski House', 'Consumer', 'USA'),
    ('Contoso Retail', 'Corporate', 'USA'),
    ('Fabrikam', 'Small Business', 'Canada'),
    ('Adventure Works', 'Enterprise', 'UK'),
    ('Northwind Traders', 'Corporate', 'Germany');

# Cell 6: Create products table
%%sql
CREATE OR REPLACE TABLE seed.products (
    product_id INT GENERATED ALWAYS AS IDENTITY (START WITH 1 INCREMENT BY 1),
    product_name VARCHAR(100),
    price DECIMAL(10, 2)
)
USING DELTA;

# Cell 7: Load products
%%sql
INSERT INTO seed.products (product_name, price)
SELECT * FROM VALUES
    ('Trail Helmet', 59.00),
    ('All-Terrain Bike', 1200.00),
    ('Hydration Pack', 45.00),
    ('Touring Tire', 38.00),
    ('Cycling Jersey', 72.00);

# Cell 8: Create orders table
%%sql
CREATE OR REPLACE TABLE seed.orders (
    order_id INT GENERATED ALWAYS AS IDENTITY (START WITH 1 INCREMENT BY 1),
    customer_id INT,
    product_id INT,
    quantity INT,
    order_date DATE
)
USING DELTA;

# Cell 9: Load orders
%%sql
INSERT INTO seed.orders (customer_id, product_id, quantity, order_date)
SELECT * FROM VALUES
    (1, 1, 2, '2026-08-01'),
    (1, 2, 1, '2026-08-01'),
    (2, 3, 5, '2026-08-02'),
    (2, 4, 3, '2026-08-03'),
    (3, 2, 1, '2026-08-04'),
    (4, 1, 4, '2026-08-05'),
    (4, 5, 2, '2026-08-06'),
    (5, 3, 1, '2026-08-07'),
    (5, 4, 2, '2026-08-08'),
    (1, 5, 1, '2026-08-09');

# Cell 10: Verify customers
%%sql
SELECT COUNT(*) as row_count, 'customers' as table_name FROM seed.customers;

# Cell 11: Verify products
%%sql
SELECT COUNT(*) as row_count, 'products' as table_name FROM seed.products;

# Cell 12: Verify orders
%%sql
SELECT COUNT(*) as row_count, 'orders' as table_name FROM seed.orders;

# Cell 13: Check total revenue
%%sql
SELECT SUM(p.price * o.quantity) as total_revenue
FROM seed.orders o
JOIN seed.products p ON o.product_id = p.product_id;
