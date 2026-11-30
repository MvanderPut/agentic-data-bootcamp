"""Generate the importable Fabric notebook from the embedded Spark SQL."""

import json
import re
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]

SEED_DDL = """\
CREATE SCHEMA IF NOT EXISTS seed;

CREATE TABLE IF NOT EXISTS seed.customers (
    customer_id INT NOT NULL,
    customer_name STRING NOT NULL,
    segment STRING NOT NULL,
    country STRING NOT NULL
) USING DELTA;

CREATE TABLE IF NOT EXISTS seed.products (
    product_id INT NOT NULL,
    product_name STRING NOT NULL,
    category STRING NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL
) USING DELTA;

CREATE TABLE IF NOT EXISTS seed.orders (
    order_id INT NOT NULL,
    order_date DATE NOT NULL,
    customer_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity INT NOT NULL
) USING DELTA;
"""

SEED_LOAD = """\
MERGE INTO seed.customers AS target
USING (SELECT * FROM VALUES
    (1, 'Alpine Ski House', 'Consumer', 'United States'),
    (2, 'Contoso Retail', 'Corporate', 'United States'),
    (3, 'Fabrikam', 'Small Business', 'Canada'),
    (4, 'Adventure Works', 'Enterprise', 'United Kingdom'),
    (5, 'Northwind Traders', 'Corporate', 'Germany')
 AS sample(customer_id, customer_name, segment, country)) AS source
ON target.customer_id = source.customer_id
WHEN NOT MATCHED THEN INSERT (
    customer_id, customer_name, segment, country
) VALUES (
    source.customer_id, source.customer_name, source.segment, source.country
);

MERGE INTO seed.products AS target
USING (SELECT * FROM VALUES
    (101, 'Trail Helmet', 'Safety', CAST(59 AS DECIMAL(10,2))),
    (102, 'All-Terrain Bike', 'Bikes', CAST(1200 AS DECIMAL(10,2))),
    (103, 'Hydration Pack', 'Accessories', CAST(45 AS DECIMAL(10,2))),
    (104, 'Touring Tire', 'Components', CAST(38 AS DECIMAL(10,2))),
    (105, 'Cycling Jersey', 'Apparel', CAST(72 AS DECIMAL(10,2)))
 AS sample(product_id, product_name, category, unit_price)) AS source
ON target.product_id = source.product_id
WHEN NOT MATCHED THEN INSERT (
    product_id, product_name, category, unit_price
) VALUES (
    source.product_id, source.product_name, source.category, source.unit_price
);

MERGE INTO seed.orders AS target
USING (SELECT * FROM VALUES
    (1001, DATE '2026-08-01', 1, 101, 2),
    (1002, DATE '2026-08-02', 2, 102, 1),
    (1003, DATE '2026-08-02', 1, 103, 3),
    (1004, DATE '2026-08-03', 3, 104, 8),
    (1005, DATE '2026-08-04', 4, 102, 2),
    (1006, DATE '2026-08-05', 5, 105, 5),
    (1007, DATE '2026-08-06', 2, 101, 4),
    (1008, DATE '2026-08-07', 3, 103, 2),
    (1009, DATE '2026-08-08', 4, 104, 10),
    (1010, DATE '2026-08-09', 5, 102, 1)
 AS sample(order_id, order_date, customer_id, product_id, quantity)) AS source
ON target.order_id = source.order_id
WHEN NOT MATCHED THEN INSERT (
    order_id, order_date, customer_id, product_id, quantity
) VALUES (
    source.order_id, source.order_date, source.customer_id,
    source.product_id, source.quantity
);
"""


def cell(kind, text):
    result = {"cell_type": kind, "metadata": {}, "source": text.splitlines(keepends=True)}
    if kind == "code":
        result.update(execution_count=None, outputs=[])
    return result


def build():
    ddl = SEED_DDL
    load = SEED_LOAD
    cells = [
        cell("markdown", "# Load the sales Lakehouse\n\n"
             "Attach your schema-enabled `sales_lakehouse` as the default Lakehouse "
             "before running. Its first code cell sizes the session for your workspace's starter "
             "pool: one 4-vCore driver and one 4-vCore executor, as the README describes. "
             "This notebook creates and loads only the three `seed` Delta tables. "
             "It never deletes or overwrites existing data.\n"),
        cell("code", "%%configure\n" + json.dumps({
            "driverCores": 4,
            "executorCores": 4,
            "driverMemory": "28g",
            "executorMemory": "28g",
            "numExecutors": 1,
            "conf": {
                "spark.dynamicAllocation.enabled": "true",
                "spark.dynamicAllocation.minExecutors": "1",
                "spark.dynamicAllocation.maxExecutors": "1",
                "spark.sql.shuffle.partitions": "2",
            },
        }, indent=2) + "\n"),
        cell("code", "context = notebookutils.runtime.context\n"
             "if context.get('defaultLakehouseName') != 'sales_lakehouse':\n"
             "    raise RuntimeError('Attach sales_lakehouse as the default Lakehouse before running.')\n"
             "spark.conf.set('spark.sql.shuffle.partitions', '2')\n"),
    ]
    for statement in ddl.split(";"):
        if statement.strip():
            cells.append(cell("code", "%%sql\n" + statement.strip() + ";\n"))
    sources = re.findall(
        r"MERGE INTO seed\.(\w+) AS target\s+USING \((SELECT \* FROM VALUES.*?"
        r" AS sample\(.*?\))\) AS source",
        load, re.DOTALL,
    )
    if len(sources) != 3:
        raise ValueError("Expected exactly three sample MERGE sources")
    expected = {
        table: query
        for table, query in sources
    }
    cells.append(cell("code",
        "expected_queries = " + repr(expected) + "\n"
        "for table, query in expected_queries.items():\n"
        "    expected = spark.sql(query)\n"
        "    actual = spark.table(f'seed.{table}').select(*expected.columns)\n"
        "    if actual.exceptAll(expected).limit(1).count():\n"
        "        raise RuntimeError(f'seed.{table} contains different or duplicate rows. '\n"
        "                           'No sample rows were loaded; inspect existing data.')\n"))
    for statement in load.split(";"):
        if statement.strip():
            cells.append(cell("code", "%%sql\n" + statement.strip() + ";\n"))
    cells.append(cell("code",
        "for table, query in expected_queries.items():\n"
        "    expected = spark.sql(query)\n"
        "    actual = spark.table(f'seed.{table}').select(*expected.columns)\n"
        "    if (actual.exceptAll(expected).limit(1).count()\n"
        "            or expected.exceptAll(actual).limit(1).count()):\n"
        "        raise RuntimeError(f'Sample verification failed for seed.{table}')\n"
        "    print(f'seed.{table}: {actual.count()} verified rows')\n"
        "display(spark.sql('SELECT COUNT(*) AS orders, '\n"
        "                  'SUM(o.quantity * p.unit_price) AS revenue '\n"
        "                  'FROM seed.orders o JOIN seed.products p '\n"
        "                  'ON o.product_id = p.product_id'))\n"))
    notebook = {
        "nbformat": 4,
        "nbformat_minor": 5,
        "metadata": {
            "kernelspec": {
                "display_name": "Synapse PySpark",
                "language": "python",
                "name": "synapse_pyspark",
            },
            "language_info": {"name": "python"},
        },
        "cells": cells,
    }
    for index, value in enumerate(cells):
        value["id"] = f"sales-load-{index:02d}"
    output = ROOT / "notebooks/load_sales_lakehouse.ipynb"
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(json.dumps(notebook, indent=2) + "\n", encoding="utf-8")
    return output


if __name__ == "__main__":
    print(build())
