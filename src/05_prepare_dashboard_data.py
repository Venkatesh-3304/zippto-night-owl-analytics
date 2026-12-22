"""
M5 - Dashboard Data Preparation

Objective:
Prepare a compact analytical dataset for the Streamlit
dashboard using validated M1 and M2 data.

Preserve the information required for dynamic filtering,
financial metrics, repeat rate and store-level drill-down.
"""

import duckdb
from pathlib import Path


# --------------------------------------------------
# 1. Define project paths
# --------------------------------------------------

PROJECT_ROOT = Path(__file__).resolve().parents[1]

DATABASE_PATH = PROJECT_ROOT / "data" / "zippto.duckdb"

OUTPUT_DIR = PROJECT_ROOT / "data" / "dashboard"

OUTPUT_FILE = OUTPUT_DIR / "dashboard_metrics.parquet"

OUTPUT_DIR.mkdir(parents=True, exist_ok=True)

assert DATABASE_PATH.exists(), "Database not found."


# --------------------------------------------------
# 2. Connect to the existing DuckDB database
# --------------------------------------------------

conn = duckdb.connect(
    str(DATABASE_PATH),
    read_only=True
)

print("Database connected successfully.")


# --------------------------------------------------
# 3. Prepare dashboard-ready analytical data
# --------------------------------------------------

dashboard_query = """
    WITH customer_keys AS MATERIALIZED (

        SELECT

            customer_id,

           CAST(UUID() AS VARCHAR) AS customer_key,

            experiment_group

        FROM raw_experiment_assignment

    )

    SELECT

        k.customer_key,

        o.city,

        o.store_id,

        DATE_TRUNC(
            'week', o.order_date
        )::DATE AS week_start,

        o.order_hour,

        o.time_band,

        o.launch_period,

        k.experiment_group,

        COUNT(*) AS order_count,

        COUNT(*) FILTER (
            WHERE o.is_on_time = TRUE
        ) AS on_time_orders,

        CAST(SUM(o.original_gmv) AS DOUBLE)
            AS gross_gmv,

        CAST(SUM(o.refund_gmv) AS DOUBLE)
            AS refund_gmv,

        CAST(SUM(o.adjusted_gmv) AS DOUBLE)
            AS net_gmv,

        CAST(SUM(o.discount) AS DOUBLE)
            AS discount,

        CAST(SUM(o.delivery_fee) AS DOUBLE)
            AS delivery_fee,

        CAST(SUM(o.net_revenue) AS DOUBLE)
            AS net_revenue,

        CAST(SUM(o.rider_cost) AS DOUBLE)
            AS rider_cost,

        CAST(SUM(o.packaging_cost) AS DOUBLE)
            AS packaging_cost,

        SUM(o.allocated_store_cost)
            AS store_cost,

        SUM(o.contribution_margin)
            AS contribution_margin

    FROM order_economics o

    LEFT JOIN customer_keys k
        ON o.customer_id = k.customer_id

    GROUP BY ALL
"""


# --------------------------------------------------
# 4. Export analytical data to Parquet
# --------------------------------------------------

conn.execute(f"""
    COPY (
        {dashboard_query}
    )

    TO '{OUTPUT_FILE.as_posix()}'

    (FORMAT PARQUET, COMPRESSION ZSTD)
""")

print("Dashboard dataset exported successfully.")


# --------------------------------------------------
# 5. Validate the exported dataset
# --------------------------------------------------

validation = conn.sql(f"""
    SELECT

        COUNT(*) AS analytical_rows,

        SUM(order_count) AS delivered_orders,

        COUNT(DISTINCT customer_key)
            AS unique_ordering_customers,

        COUNT(DISTINCT city) AS cities,

        COUNT(DISTINCT week_start) AS weeks,

        COUNT(*) FILTER (
            WHERE customer_key IS NULL
        ) AS missing_customer_keys,

        SUM(gross_gmv) AS gross_gmv,

        SUM(contribution_margin) AS total_margin

    FROM read_parquet('{OUTPUT_FILE.as_posix()}')
""").df()

print("\nDashboard dataset validation:")
print(validation.to_string(index=False))

assert validation["delivered_orders"].iloc[0] == 316981

assert validation["missing_customer_keys"].iloc[0] == 0

print("\nValidation checks passed.")


# --------------------------------------------------
# 6. Display file information
# --------------------------------------------------

file_size_mb = OUTPUT_FILE.stat().st_size / (1024 ** 2)

print(f"\nSaved to: {OUTPUT_FILE}")

print(f"File size: {file_size_mb:.2f} MB")


# --------------------------------------------------
# 7. Release database connection
# --------------------------------------------------

conn.close()

print("\nDatabase connection closed.")