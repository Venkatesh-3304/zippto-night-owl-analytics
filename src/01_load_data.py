import duckdb

# Create a persistent DuckDB database
conn = duckdb.connect("data/zippto.duckdb")

# Dataset names
tables = [
    "orders",
    "customers",
    "stores",
    "riders",
    "experiment_assignment",
    "cost_rider_by_hour"
]

# Import CSV files into DuckDB
for table in tables:

    conn.execute(f"""
        CREATE OR REPLACE TABLE raw_{table} AS
        SELECT *
        FROM read_csv_auto(
            'data/raw/{table}.csv',
            all_varchar = true
        )
    """)

    row_count = conn.execute(f"""
        SELECT COUNT(*)
        FROM raw_{table}
    """).fetchone()[0]

    print(f"{table}: {row_count:,} rows loaded")

conn.close()

print("\nAll CSV files imported successfully.")