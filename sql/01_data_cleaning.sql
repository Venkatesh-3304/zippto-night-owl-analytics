-- ============================================================
-- PROJECT: ZIP PTO NIGHT OWL ANALYTICS
-- MODULE: M1 - DATA QUALITY AND CLEANING
-- AUTHOR: VENKATESH RAVVA
-- DATABASE: DUCKDB
-- ============================================================
-- Objective:
-- Transform raw transaction data into a clean,
-- validated and analysis-ready dataset.
--
-- Prerequisite:
-- Raw CSV tables must be loaded before running this script.
--
-- Input:
-- raw_orders
--
-- Main Outputs:
-- clean_orders
-- data_quality_audit
-- ============================================================

-- ============================================================
-- STEP 01: EXACT DUPLICATE REMOVAL
--
-- Purpose:
-- Remove identical transaction records.
--
-- Method:
-- Use SELECT DISTINCT across all raw order columns.
--
-- Verified Result:
-- Before: 340,249 records
-- Removed: 1,133 exact duplicates
-- After: 339,116 records
--
-- Business Impact:
-- Prevents inflated order counts and financial metrics.
-- ============================================================

CREATE OR REPLACE TABLE orders_deduplicated AS
    SELECT DISTINCT *
    FROM raw_orders;

-- ============================================================
-- STEP 02: CITY STANDARDIZATION
--
-- Purpose:
-- Resolve inconsistent city names and abbreviations.
--
-- Method:
-- Use CASE, LOWER and TRIM to map city variations
-- to four canonical city names.
--
-- Verified Result:
-- 13 city variations reduced to 4 cities.
-- 102,281 records standardized.
-- No records removed.
--
-- Business Impact:
-- Ensures accurate city-level performance comparisons.
-- ============================================================

CREATE OR REPLACE TABLE orders_city_cleaned AS

    SELECT * REPLACE (

        CASE
            WHEN LOWER(TRIM(city)) IN
                ('bengaluru', 'bangalore', 'blr')
                THEN 'Bengaluru'

            WHEN LOWER(TRIM(city)) IN
                ('mumbai', 'bombay')
                THEN 'Mumbai'

            WHEN LOWER(TRIM(city)) IN
                ('hyderabad', 'hyd')
                THEN 'Hyderabad'

            WHEN LOWER(TRIM(city)) IN
                ('gurugram', 'gurgaon')
                THEN 'Gurugram'

            ELSE city

        END AS city

    )

    FROM orders_deduplicated;

-- ============================================================
-- STEP 03: TIMEZONE NORMALIZATION
--
-- Purpose:
-- Convert mixed UTC and local timestamps into IST.
--
-- Method:
-- Add 5 hours and 30 minutes to UTC-marked timestamps.
-- Treat unmarked app timestamps as IST based on
-- matching cross-system transactions.
--
-- Verified Result:
-- 102,044 UTC timestamps converted.
-- Zero failed timestamp conversions.
-- 17,677 records changed night/day classification.
--
-- Business Impact:
-- Ensures accurate night order classification,
-- hourly rider costs and profitability calculations.
-- ============================================================

CREATE OR REPLACE TABLE orders_timezone_cleaned AS

    SELECT *,

        CASE

            WHEN created_at LIKE '%Z'
            THEN
                TRY_CAST(
                    REPLACE(
                        REPLACE(created_at, 'T', ' '),
                        'Z', ''
                    ) AS TIMESTAMP
                ) + INTERVAL '5 hours 30 minutes'

            ELSE TRY_CAST(created_at AS TIMESTAMP)

        END AS created_at_ist

    FROM orders_city_cleaned;

-- ============================================================
-- STEP 04: LOGICAL DUPLICATE REMOVAL
--
-- Purpose:
-- Remove repeated business transactions that have
-- different source-system representations.
--
-- Method:
-- Compare standardized business attributes using
-- SELECT DISTINCT while excluding source-specific fields.
--
-- Verified Result:
-- Before: 339,116 records
-- Removed: 2,569 logical duplicates
-- After: 336,547 records
-- Conflicting order IDs: 0
--
-- Business Impact:
-- Prevents double-counting of orders and revenue.
-- ============================================================

CREATE OR REPLACE TABLE orders_normalized AS

    SELECT DISTINCT
        order_id,
        customer_id,
        store_id,
        rider_id,
        city,
        created_at_ist,
        status,
        gmv,
        discount,
        delivery_fee,
        promo_code,
        promised_minutes,
        delivered_minutes,
        is_test

    FROM orders_timezone_cleaned;

-- ============================================================
-- STEP 05: TEST ORDER EXCLUSION
--
-- Purpose:
-- Exclude internal test transactions from business analysis.
--
-- Method:
-- Retain records where the normalized is_test flag
-- equals false.
--
-- Verified Result:
-- Before: 336,547 records
-- Removed: 900 test records
-- After: 335,647 records
--
-- Business Impact:
-- Ensures business KPIs reflect genuine customer activity.
-- ============================================================

CREATE OR REPLACE TABLE orders_no_test AS

    SELECT *
    FROM orders_normalized
    WHERE LOWER(TRIM(is_test)) = 'false';

-- ============================================================
-- STEP 06: FINAL CLEANED TRANSACTION TABLE
--
-- Purpose:
-- Create a typed and analysis-ready transaction dataset.
--
-- Method:
-- Convert financial values into DECIMAL types.
-- Convert operational fields into appropriate data types.
-- Derive order date, hour, time band and on-time status.
-- Link refund transactions to original order IDs.
--
-- Verified Result:
-- 335,647 unique transaction records.
-- 316,981 delivered orders.
-- 8,661 cancelled orders.
-- 10,005 refund transactions.
-- Zero remaining test records.
--
-- Business Impact:
-- Provides a reliable foundation for unit economics,
-- experiment analysis and dashboard reporting.
--
-- Note:
-- Refund timestamps represent transaction time.
-- Order-level profitability must attribute refunds
-- to the original order's timestamp.
-- ============================================================

CREATE OR REPLACE TABLE clean_orders AS

    SELECT

        order_id,

        CASE
            WHEN status = 'REFUNDED'
            THEN REGEXP_REPLACE(order_id, '-R$', '')
            ELSE order_id
        END AS original_order_id,

        customer_id,
        store_id,
        rider_id,
        city,

        created_at_ist,

        CAST(created_at_ist AS DATE) AS order_date,

        EXTRACT(HOUR FROM created_at_ist)::INTEGER
            AS order_hour,

        CASE
            WHEN EXTRACT(HOUR FROM created_at_ist)
                BETWEEN 0 AND 3
            THEN 'Night'
            ELSE 'Day'
        END AS time_band,

        status,

        CAST(gmv AS DECIMAL(12,2)) AS gmv,

        CAST(discount AS DECIMAL(12,2)) AS discount,

        CAST(delivery_fee AS DECIMAL(12,2))
            AS delivery_fee,

        promo_code,

        CAST(promised_minutes AS INTEGER)
            AS promised_minutes,

        CAST(delivered_minutes AS DOUBLE)
            AS delivered_minutes,

        CAST(is_test AS BOOLEAN) AS is_test,

        CASE
            WHEN status = 'DELIVERED'
            THEN delivered_minutes::DOUBLE
                <= promised_minutes::INTEGER
            ELSE NULL
        END AS is_on_time

    FROM orders_no_test;

-- ============================================================
-- STEP 07: DATA QUALITY AUDIT
--
-- Purpose:
-- Track before-and-after record counts for every
-- major data cleaning transformation.
--
-- Method:
-- Calculate record counts dynamically from the
-- intermediate and final DuckDB tables.
--
-- Verified Result:
-- Raw records: 340,249
-- Total removed: 4,602
-- Final records: 335,647
-- Data retained: approximately 98.65%
--
-- Business Impact:
-- Provides transparency, traceability and reproducibility.
-- ============================================================

CREATE OR REPLACE TABLE data_quality_audit AS

    SELECT
        1 AS step,
        'Raw data ingestion' AS cleaning_stage,
        COUNT(*) AS records_before,
        0 AS records_removed,
        COUNT(*) AS records_after
    FROM raw_orders

    UNION ALL

    SELECT
        2,
        'Exact duplicate removal',
        (SELECT COUNT(*) FROM raw_orders),
        (SELECT COUNT(*) FROM raw_orders)
            - COUNT(*),
        COUNT(*)
    FROM orders_deduplicated

    UNION ALL

    SELECT
        3,
        'City standardization',
        (SELECT COUNT(*) FROM orders_deduplicated),
        0,
        COUNT(*)
    FROM orders_city_cleaned

    UNION ALL

    SELECT
        4,
        'Timezone normalization',
        (SELECT COUNT(*) FROM orders_city_cleaned),
        0,
        COUNT(*)
    FROM orders_timezone_cleaned

    UNION ALL

    SELECT
        5,
        'Logical duplicate removal',
        (SELECT COUNT(*) FROM orders_timezone_cleaned),
        (SELECT COUNT(*) FROM orders_timezone_cleaned)
            - COUNT(*),
        COUNT(*)
    FROM orders_normalized

    UNION ALL

    SELECT
        6,
        'Test order removal',
        (SELECT COUNT(*) FROM orders_normalized),
        (SELECT COUNT(*) FROM orders_normalized)
            - COUNT(*),
        COUNT(*)
    FROM orders_no_test

    UNION ALL

    SELECT
        7,
        'Final analytical table',
        (SELECT COUNT(*) FROM orders_no_test),
        (SELECT COUNT(*) FROM orders_no_test)
            - COUNT(*),
        COUNT(*)
    FROM clean_orders;