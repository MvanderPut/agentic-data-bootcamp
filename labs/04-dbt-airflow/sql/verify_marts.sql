-- Run in the sales_lakehouse SQL analytics endpoint after the dbt Build.
-- These read-only T-SQL queries do not require a Spark session.
SELECT TOP (20) *
FROM dbo.fct_sales
ORDER BY order_date DESC, sales_amount DESC, order_id;

SELECT customer_name, SUM(sales_amount) AS revenue
FROM dbo.fct_sales
GROUP BY customer_name
ORDER BY revenue DESC;

SELECT COUNT(*) AS orders, SUM(sales_amount) AS revenue
FROM dbo.fct_sales;

SELECT *
FROM seed.orders
WHERE order_id = 1002;

SELECT *
FROM dbo.stg_orders
WHERE order_id = 1002;

SELECT order_id, customer_name, product_name, quantity, unit_price,
       sales_amount, quantity * unit_price AS recalculated_sales_amount
FROM dbo.fct_sales
WHERE order_id = 1002;
